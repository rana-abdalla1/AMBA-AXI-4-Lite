
module axi4_lite (
    input              aclk,
    input              aresetn,
    // External input that drive the master
    input      [31:0]  ext_awaddr_in,
    input      [2:0]   ext_awprot_in,
    input      [31:0]  ext_wdata_in,
    input      [3:0]   ext_wstrb_in,
    input      [31:0]  ext_araddr_in,
    input      [2:0]   ext_arprot_in
);

    // Master-side wires
    wire [31:0] awaddr_out;
    wire [2:0]  awprot_out;
    wire        awvalid_out;
    wire        awready_in;

    wire [31:0] wdata_out;
    wire [3:0]  wstrb_out;
    wire        wvalid_out;
    wire        wready_in;

    wire [1:0]  bresp_in;
    wire        bvalid_in;
    wire        bready_out;

    wire [31:0] araddr_out;
    wire [2:0]  arprot_out;
    wire        arvalid_out;
    wire        arready_in;

    wire [31:0] rdata_in;
    wire [1:0]  rresp_in;
    wire        rvalid_in;
    wire        rready_out;

    // Slave-side wires
    wire [31:0] awaddr_in;
    wire [2:0]  awprot_in;
    wire        awvalid_in;
    wire        awready_out;

    wire [31:0] wdata_in;
    wire [3:0]  wstrb_in;
    wire        wvalid_in;
    wire        wready_out;

    wire [1:0]  bresp_out;
    wire        bvalid_out;
    wire        bready_in;

    wire [31:0] araddr_in;
    wire [2:0]  arprot_in;
    wire        arvalid_in;
    wire        arready_out;

    wire [31:0] rdata_out;
    wire [1:0]  rresp_out;
    wire        rvalid_out;
    wire        rready_in;

    // Master
    axi4_lite_master u_master (
        .aclk       (aclk),
        .aresetn    (aresetn),
        // Write Address Channel
        .awaddr_out (awaddr_out),
        .awprot_out (awprot_out),
        .awvalid_out(awvalid_out),
        .awready_in (awready_in),
        .awaddr_in  (ext_awaddr_in),
        .awprot_in  (ext_awprot_in),
        // Write Data Channel
        .wdata_out  (wdata_out),
        .wstrb_out  (wstrb_out),
        .wvalid_out (wvalid_out),
        .wready_in  (wready_in),
        .wdata_in   (ext_wdata_in),
        .wstrb_in   (ext_wstrb_in),
        // Write Response Channel
        .bresp_in   (bresp_in),
        .bvalid_in  (bvalid_in),
        .bready_out (bready_out),
        // Read Address Channel
        .araddr_out (araddr_out),
        .arprot_out (arprot_out),
        .arvalid_out(arvalid_out),
        .arready_in (arready_in),
        .araddr_in  (ext_araddr_in),
        .arprot_in  (ext_arprot_in),
        // Read Data Channel
        .rdata_in   (rdata_in),
        .rresp_in   (rresp_in),
        .rvalid_in  (rvalid_in),
        .rready_out (rready_out)
    );

    // Slave
    axi4_lite_slave u_slave (
        .aclk       (aclk),
        .aresetn    (aresetn),
        // Write Address Channel
        .awaddr_in  (awaddr_in),
        .awprot_in  (awprot_in),
        .awvalid_in (awvalid_in),
        .awready_out(awready_out),
        // Write Data Channel
        .wdata_in   (wdata_in),
        .wstrb_in   (wstrb_in),
        .wvalid_in  (wvalid_in),
        .wready_out (wready_out),
        // Write Response Channel
        .bresp_out  (bresp_out),
        .bvalid_out (bvalid_out),
        .bready_in  (bready_in),
        // Read Address Channel
        .araddr_in  (araddr_in),
        .arprot_in  (arprot_in),
        .arvalid_in (arvalid_in),
        .arready_out(arready_out),
        // Read Data Channel
        .rdata_out  (rdata_out),
        .rresp_out  (rresp_out),
        .rvalid_out (rvalid_out),
        .rready_in  (rready_in)
    );

    //wiring between master and slave
    assign awaddr_in   = awaddr_out;
    assign awprot_in   = awprot_out;
    assign awvalid_in  = awvalid_out;
    assign awready_in  = awready_out;

    assign wdata_in    = wdata_out;
    assign wstrb_in    = wstrb_out;
    assign wvalid_in   = wvalid_out;
    assign wready_in   = wready_out;

    assign bresp_in    = bresp_out;
    assign bvalid_in   = bvalid_out;
    assign bready_in   = bready_out;

    assign araddr_in   = araddr_out;
    assign arprot_in   = arprot_out;
    assign arvalid_in  = arvalid_out;
    assign arready_in  = arready_out;

    assign rdata_in    = rdata_out;
    assign rresp_in    = rresp_out;
    assign rvalid_in   = rvalid_out;
    assign rready_in   = rready_out;

endmodule
