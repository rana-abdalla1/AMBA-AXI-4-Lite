
module axi4_lite_slave (
    input              aclk,
    input              aresetn,
    // Write Address Channel
    input      [31:0]  awaddr_in,
    input      [2:0]   awprot_in,
    input              awvalid_in,
    output reg         awready_out,
    // Write Data Channel
    input      [31:0]  wdata_in,
    input      [3:0]   wstrb_in,
    input              wvalid_in,
    output reg         wready_out,
    // Write Response Channel
    output reg [1:0]   bresp_out,
    output reg         bvalid_out,
    input              bready_in,
    // Read Address Channel
    input      [31:0]  araddr_in,
    input      [2:0]   arprot_in,
    input              arvalid_in,
    output reg         arready_out,
    // Read Data Channel
    output reg [31:0]  rdata_out,
    output reg [1:0]   rresp_out,
    output reg         rvalid_out,
    input              rready_in
);

    // 8-location register file with address decoding
    reg [31:0] register_file [0:7];

    // Write transaction state tracking
    reg [31:0] awaddr_save;
    reg [31:0] wdata_save;
    reg [3:0]  wstrb_save;
    reg        aw_seen, w_seen;

    // Read transaction state tracking
    reg [31:0] araddr_save;

    // Address decode logic
    wire [2:0] write_reg_addr = awaddr_save[4:2];
    wire [2:0] read_reg_addr = araddr_in[4:2];

    // Initialize register file
    integer i;
    initial begin
        for (i = 0; i < 8; i = i + 1) begin
            register_file[i] = 32'h0000_0000;
        end
    end

    // Write busy flag
    wire write_busy = bvalid_out || aw_seen || w_seen;

    // Write address and data handling
    always @(posedge aclk or negedge aresetn) begin
      if (!aresetn) begin
        awready_out <= 1'b1;
        wready_out  <= 1'b1;
        aw_seen     <= 1'b0;
        w_seen      <= 1'b0;
        awaddr_save <= 32'd0;
        wdata_save  <= 32'd0;
        wstrb_save  <= 4'd0;
        for (i = 0; i < 8; i = i + 1) begin
            register_file[i] <= 32'h0000_0000;
        end
      end else begin
        awready_out <= (!aw_seen) && (!bvalid_out);
        wready_out  <= (!w_seen) && (!bvalid_out);

        if (awvalid_in && awready_out) begin
          awaddr_save <= awaddr_in;
          aw_seen     <= 1'b1;
        end

        if (wvalid_in && wready_out) begin
          if (wstrb_in[0]) wdata_save[7:0]   <= wdata_in[7:0];
          if (wstrb_in[1]) wdata_save[15:8]  <= wdata_in[15:8];
          if (wstrb_in[2]) wdata_save[23:16] <= wdata_in[23:16];
          if (wstrb_in[3]) wdata_save[31:24] <= wdata_in[31:24];
          wstrb_save <= wstrb_in;
          w_seen <= 1'b1;
        end
      end
    end

    // Write response and register file update
    always @(posedge aclk or negedge aresetn) begin
      if (!aresetn) begin
        bvalid_out <= 1'b0;
        bresp_out  <= 2'b00;
      end else begin
        if (!bvalid_out && aw_seen && w_seen) begin
          if (wstrb_save[0]) register_file[write_reg_addr][7:0]   <= wdata_save[7:0];
          if (wstrb_save[1]) register_file[write_reg_addr][15:8]  <= wdata_save[15:8];
          if (wstrb_save[2]) register_file[write_reg_addr][23:16] <= wdata_save[23:16];
          if (wstrb_save[3]) register_file[write_reg_addr][31:24] <= wdata_save[31:24];
          
          bresp_out  <= 2'b00;
          bvalid_out <= 1'b1;
        end

        if (bvalid_out && bready_in) begin
          bvalid_out <= 1'b0;
          aw_seen    <= 1'b0;
          w_seen     <= 1'b0;
        end
      end
    end

    // Read address and data handling
    always @(posedge aclk or negedge aresetn) begin
      if (!aresetn) begin
        arready_out <= 1'b1;
        rvalid_out  <= 1'b0;
        rdata_out   <= 32'd0;
        rresp_out   <= 2'b00;
        araddr_save <= 32'd0;
      end else begin
        arready_out <= !rvalid_out;

        if (arvalid_in && arready_out) begin
          araddr_save <= araddr_in;
          rdata_out   <= register_file[read_reg_addr];
          rresp_out   <= 2'b00;
          rvalid_out  <= 1'b1;
        end

        if (rvalid_out && rready_in) begin
          rvalid_out <= 1'b0;
        end
      end
    end

endmodule
