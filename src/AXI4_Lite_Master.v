module axi4_lite_master (
    input              aclk,
    input              aresetn,
    // Write Address Channel
    output reg [31:0]  awaddr_out,
    output reg [2:0]   awprot_out,
    output reg         awvalid_out,
    input              awready_in,
    // External inputs to control master
    input      [31:0]  awaddr_in,
    input      [2:0]   awprot_in,
    // Write Data Channel
    output reg [31:0]  wdata_out,
    output reg [3:0]   wstrb_out,
    output reg         wvalid_out,
    input              wready_in,
    // External inputs to control master
    input      [31:0]  wdata_in,
    input      [3:0]   wstrb_in,
    // Write Response Channel
    input      [1:0]   bresp_in,
    input              bvalid_in,
    output reg         bready_out,
    // Read Address Channel
    output reg [31:0]  araddr_out,
    output reg [2:0]   arprot_out,
    output reg         arvalid_out,
    input              arready_in,
    // External inputs to control master
    input      [31:0]  araddr_in,
    input      [2:0]   arprot_in,
    // Read Data Channel
    input      [31:0]  rdata_in,
    input      [1:0]   rresp_in,
    input              rvalid_in,
    output reg         rready_out
);

    // Change detection registers
    reg [31:0] awaddr_in_q, wdata_in_q, araddr_in_q;
    reg [2:0]  awprot_in_q, arprot_in_q;
    reg [3:0]  wstrb_in_q;

    // Update previous values for change detection
    always @(posedge aclk or negedge aresetn) begin
      if (!aresetn) begin
        awaddr_in_q <= 32'hDEAD_BEEF; 
        awprot_in_q <= 3'd5;
        wdata_in_q  <= 32'hCAFE_BABE; 
        wstrb_in_q  <= 4'hA;
        araddr_in_q <= 32'hFEED_FACE; 
        arprot_in_q <= 3'd3;
      end else begin
        awaddr_in_q <= awaddr_in; 
        awprot_in_q <= awprot_in;
        wdata_in_q  <= wdata_in;  
        wstrb_in_q  <= wstrb_in;
        araddr_in_q <= araddr_in; 
        arprot_in_q <= arprot_in;
      end
    end

    // Change detection logic
    wire start_write = (awaddr_in_q != awaddr_in) ||
                       (awprot_in_q != awprot_in) ||
                       (wdata_in_q  != wdata_in)  ||
                       (wstrb_in_q  != wstrb_in);

    wire start_read  = (araddr_in_q != araddr_in) ||
                       (arprot_in_q != arprot_in);

    // Transaction busy flags
    reg wr_busy, rd_busy;

    // Write Address Channel
    always @(posedge aclk or negedge aresetn) begin
      if (!aresetn) begin
        awaddr_out  <= 32'd0;
        awprot_out  <= 3'd0;
        awvalid_out <= 1'b0;
      end else begin
        if (!awvalid_out && !wr_busy && start_write) begin
          awaddr_out  <= awaddr_in;
          awprot_out  <= awprot_in;
          awvalid_out <= 1'b1;
        end
        if (awvalid_out && awready_in) begin
          awvalid_out <= 1'b0;
        end
      end
    end

    // Write Data Channel
    always @(posedge aclk or negedge aresetn) begin
      if (!aresetn) begin
        wdata_out  <= 32'd0;
        wstrb_out  <= 4'd0;
        wvalid_out <= 1'b0;
      end else begin
        if (!wvalid_out && !wr_busy && start_write) begin
          wdata_out  <= wdata_in;
          wstrb_out  <= wstrb_in;
          wvalid_out <= 1'b1;
        end
        if (wvalid_out && wready_in) begin
          wvalid_out <= 1'b0;
        end
      end
    end

    // Write Response Channel
    always @(posedge aclk or negedge aresetn) begin
      if (!aresetn) begin
        bready_out <= 1'b0;
        wr_busy    <= 1'b0;
      end else begin
        if (!wr_busy && start_write) begin
          wr_busy <= 1'b1;
        end
        
        bready_out <= 1'b1;

        if (wr_busy && bvalid_in && bready_out) begin
          wr_busy <= 1'b0;
        end
      end
    end

    // Read Address Channel
    always @(posedge aclk or negedge aresetn) begin
      if (!aresetn) begin
        araddr_out  <= 32'd0;
        arprot_out  <= 3'd0;
        arvalid_out <= 1'b0;
      end else begin
        if (!arvalid_out && !rd_busy && start_read) begin
          araddr_out  <= araddr_in;
          arprot_out  <= arprot_in;
          arvalid_out <= 1'b1;
        end
        if (arvalid_out && arready_in) begin
          arvalid_out <= 1'b0;
        end
      end
    end

    // Read Data Channel
    reg [31:0] rdata_save;
    reg [1:0]  rresp_save;

    always @(posedge aclk or negedge aresetn) begin
      if (!aresetn) begin
        rready_out <= 1'b0;
        rd_busy    <= 1'b0;
        rdata_save <= 32'd0;
        rresp_save <= 2'b00;
      end else begin
        if (!rd_busy && start_read) begin
          rd_busy <= 1'b1;
        end
        
        rready_out <= 1'b1;

        if (rvalid_in && rready_out) begin
          rdata_save <= rdata_in;
          rresp_save <= rresp_in;
          rd_busy    <= 1'b0;
        end
      end
    end

endmodule