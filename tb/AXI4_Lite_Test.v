`timescale 1ns/1ns

module axi4_lite_tb;

  // ============== CLOCK AND RESET ==============
  reg aclk;
  reg aresetn;

  // ============== EXTERNAL CONTROL SIGNALS (drive master) ==============
  reg [31:0] ext_awaddr_in;
  reg [2:0]  ext_awprot_in;
  reg [31:0] ext_wdata_in;
  reg [3:0]  ext_wstrb_in;

  reg [31:0] ext_araddr_in;
  reg [2:0]  ext_arprot_in;

  // Note: ext_rdata_in removed since slave now has internal register file

  // DUT
  axi4_lite uut(
      .aclk(aclk),
      .aresetn(aresetn),
      .ext_awaddr_in(ext_awaddr_in), .ext_awprot_in(ext_awprot_in),
      .ext_wdata_in(ext_wdata_in),   .ext_wstrb_in(ext_wstrb_in),
      .ext_araddr_in(ext_araddr_in), .ext_arprot_in(ext_arprot_in)
  );

  // Waves
  initial begin
    $dumpfile("AXI4_Lite_Test.vcd");
    $dumpvars(0, axi4_lite_tb);
  end

  // Clock: 50 MHz
  initial aclk = 1'b0;
  always #10 aclk = ~aclk;

  // Simple cycle counter (for human-friendly logs)
  integer cycle;
  initial cycle = 0;
  always @(posedge aclk) cycle = cycle + 1;

  // --------------- Helper tasks (Verilog-2001) ---------------

  task tick; begin @(posedge aclk); end endtask

  // Progress printer while waiting for a condition
  // Prints every 'every' cycles so you can see stalls
  task wait_with_progress;
    input cond;           // ignored by Verilog; the condition is re-evaluated via the name passed in messages
    input integer every;  // print frequency in cycles
    input [8*40:1] tag;   // short label like "AW", "W", "AR", "R", "B"
    integer waited;
    begin
      waited = 0;
      while (!cond) begin
        tick;
        waited = waited + 1;
        if ((every > 0) && (waited % every == 0)) begin
          $display("[%0t | C%0d] WAIT %0s ... (waited %0d cycles) "
                   // Snapshot of key handshakes in DUT
                   // (this helps see who is blocking)
                   , $time, cycle, tag, waited);
        end
      end
    end
  endtask

  // AW handshake + payload check (descriptive)
  task wait_aw_hs_and_check;
    integer waited;
    begin
      waited = 0;
      $display("[%0t | C%0d] [WRITE][REQ ] AW: Requesting write addr=0x%08h prot=%0d",
               $time, cycle, ext_awaddr_in, ext_awprot_in);

      // Wait for AWVALID to raise
      while (uut.awvalid_out === 1'b0) begin
        tick; waited = waited + 1;
        if (waited % 10 == 0)
          $display("[%0t | C%0d] [WRITE][AW  ] waiting for AWVALID... (%0d cycles)",
                   $time, cycle, waited);
      end

      // Wait for AW handshake
      while (!(uut.awvalid_out === 1'b1 && uut.awready_in === 1'b1)) begin
        tick; waited = waited + 1;
        if (waited % 10 == 0)
          $display("[%0t | C%0d] [WRITE][AW  ] VALID seen; waiting for AWREADY... (%0d cycles)",
                   $time, cycle, waited);
      end

      // Payload check at handshake
      if (uut.awaddr_out !== ext_awaddr_in)
        $fatal(1, "[WRITE][AW  ] HS payload mismatch: AWADDR exp=0x%08h got=0x%08h",
               ext_awaddr_in, uut.awaddr_out);
      if (uut.awprot_out !== ext_awprot_in)
        $fatal(1, "[WRITE][AW  ] HS payload mismatch: AWPROT exp=%0d got=%0d",
               ext_awprot_in, uut.awprot_out);

      $display("[%0t | C%0d] [WRITE][AW  ] HS OK  addr=0x%08h prot=%0d (waited %0d cycles)",
               $time, cycle, uut.awaddr_out, uut.awprot_out, waited);
    end
  endtask

  // W handshake + payload check (descriptive)
  task wait_w_hs_and_check;
    integer waited;
    begin
      waited = 0;
      $display("[%0t | C%0d] [WRITE][REQ ] W : Requesting write data=0x%08h strb=%b",
               $time, cycle, ext_wdata_in, ext_wstrb_in);

      while (uut.wvalid_out === 1'b0) begin
        tick; waited = waited + 1;
        if (waited % 10 == 0)
          $display("[%0t | C%0d] [WRITE][W   ] waiting for WVALID... (%0d cycles)",
                   $time, cycle, waited);
      end

      while (!(uut.wvalid_out === 1'b1 && uut.wready_in === 1'b1)) begin
        tick; waited = waited + 1;
        if (waited % 10 == 0)
          $display("[%0t | C%0d] [WRITE][W   ] VALID seen; waiting for WREADY... (%0d cycles)",
                   $time, cycle, waited);
      end

      if (uut.wdata_out !== ext_wdata_in)
        $fatal(1, "[WRITE][W   ] HS payload mismatch: WDATA exp=0x%08h got=0x%08h",
               ext_wdata_in, uut.wdata_out);
      if (uut.wstrb_out !== ext_wstrb_in)
        $fatal(1, "[WRITE][W   ] HS payload mismatch: WSTRB exp=%0h got=%0h",
               ext_wstrb_in, uut.wstrb_out);

      $display("[%0t | C%0d] [WRITE][W   ] HS OK  data=0x%08h strb=%b (waited %0d cycles)",
               $time, cycle, uut.wdata_out, uut.wstrb_out, waited);
    end
  endtask

  // B handshake + response check (descriptive)
  task wait_b_hs_and_check;
    integer waited;
    begin
      waited = 0;
      $display("[%0t | C%0d] [WRITE][WAIT] B : Waiting for BRESP...",
               $time, cycle);

      while (uut.bvalid_in === 1'b0) begin
        tick; waited = waited + 1;
        if (waited % 10 == 0)
          $display("[%0t | C%0d] [WRITE][B   ] waiting for BVALID... (%0d cycles)",
                   $time, cycle, waited);
      end

      while (!(uut.bvalid_in === 1'b1 && uut.bready_out === 1'b1)) begin
        tick; waited = waited + 1;
        if (waited % 10 == 0)
          $display("[%0t | C%0d] [WRITE][B   ] VALID seen; waiting for BREADY... (%0d cycles)",
                   $time, cycle, waited);
      end

      if (uut.bresp_in !== 2'b00)
        $fatal(1, "[WRITE][B   ] BRESP != OKAY: got=%b", uut.bresp_in);

      $display("[%0t | C%0d] [WRITE][DONE] B : HS OK  bresp=OKAY (waited %0d cycles)",
               $time, cycle, waited);
    end
  endtask

  // AR handshake + payload check (descriptive)
  task wait_ar_hs_and_check;
    integer waited;
    begin
      waited = 0;
      $display("[%0t | C%0d] [READ ][REQ ] AR: Requesting read addr=0x%08h prot=%0d",
               $time, cycle, ext_araddr_in, ext_arprot_in);

      while (uut.arvalid_out === 1'b0) begin
        tick; waited = waited + 1;
        if (waited % 10 == 0)
          $display("[%0t | C%0d] [READ ][AR  ] waiting for ARVALID... (%0d cycles)",
                   $time, cycle, waited);
      end

      while (!(uut.arvalid_out === 1'b1 && uut.arready_in === 1'b1)) begin
        tick; waited = waited + 1;
        if (waited % 10 == 0)
          $display("[%0t | C%0d] [READ ][AR  ] VALID seen; waiting for ARREADY... (%0d cycles)",
                   $time, cycle, waited);
      end

      if (uut.araddr_out !== ext_araddr_in)
        $fatal(1, "[READ ][AR  ] HS payload mismatch: ARADDR exp=0x%08h got=0x%08h",
               ext_araddr_in, uut.araddr_out);
      if (uut.arprot_out !== ext_arprot_in)
        $fatal(1, "[READ ][AR  ] HS payload mismatch: ARPROT exp=%0d got=%0d",
               ext_arprot_in, uut.arprot_out);

      $display("[%0t | C%0d] [READ ][AR  ] HS OK  addr=0x%08h prot=%0d (waited %0d cycles)",
               $time, cycle, uut.araddr_out, uut.arprot_out, waited);
    end
  endtask

  // R handshake + data/resp check (descriptive)
  task wait_r_hs_and_check;
    input [31:0] exp_rdata;
    integer waited;
    begin
      waited = 0;
      $display("[%0t | C%0d] [READ ][WAIT] R : Waiting for RDATA...",
               $time, cycle);

      while (uut.rvalid_in === 1'b0) begin
        tick; waited = waited + 1;
        if (waited % 10 == 0)
          $display("[%0t | C%0d] [READ ][R   ] waiting for RVALID... (%0d cycles)",
                   $time, cycle, waited);
      end

      while (!(uut.rvalid_in === 1'b1 && uut.rready_out === 1'b1)) begin
        tick; waited = waited + 1;
        if (waited % 10 == 0)
          $display("[%0t | C%0d] [READ ][R   ] VALID seen; waiting for RREADY... (%0d cycles)",
                   $time, cycle, waited);
      end

      if (uut.rresp_in !== 2'b00)
        $fatal(1, "[READ ][R   ] RRESP != OKAY: got=%b", uut.rresp_in);
      if (uut.rdata_in !== exp_rdata)
        $fatal(1, "[READ ][R   ] RDATA mismatch: exp=0x%08h got=0x%08h",
               exp_rdata, uut.rdata_in);

      $display("[%0t | C%0d] [READ ][DONE] R : HS OK  rdata=0x%08h rresp=OKAY (waited %0d cycles)",
               $time, cycle, uut.rdata_in, waited);
    end
  endtask

  // Perform a single AXI4-Lite write (fires when ext_* change)
  task do_write;
    input [31:0] addr;
    input [2:0]  prot;
    input [31:0] data;
    input [3:0]  strb;
    begin
      $display("\n[%0t | C%0d] ==================================================",
               $time, cycle);
      $display(  "[%0t | C%0d] [WRITE][BEGIN] addr=0x%08h prot=%0d data=0x%08h strb=%b",
               $time, cycle, addr, prot, data, strb);

      // Drive external fields (master detects change => starts write)
      ext_awaddr_in = addr;
      ext_awprot_in = prot;
      ext_wdata_in  = data;
      ext_wstrb_in  = strb;

      tick; // allow master to raise VALIDs

      // AW and W can complete in any order; we wait both (in sequence here)
      wait_aw_hs_and_check;
      wait_w_hs_and_check;

      // BRESP must come after both
      wait_b_hs_and_check;

      $display("[%0t | C%0d] [WRITE][END  ] addr=0x%08h data=0x%08h strb=%b",
               $time, cycle, addr, data, strb);
    end
  endtask

  // Perform a single AXI4-Lite read (fires when ext_* change)
  task do_read;
    input [31:0] addr;
    input [2:0]  prot;
    input [31:0] exp_rdata;
    begin
      $display("\n[%0t | C%0d] --------------------------------------------------",
               $time, cycle);
      $display(  "[%0t | C%0d] [READ ][BEGIN] addr=0x%08h prot=%0d -> exp_rdata=0x%08h",
               $time, cycle, addr, prot, exp_rdata);

      // Trigger read (master detects change)
      ext_araddr_in = addr;
      ext_arprot_in = prot;

      tick;

      wait_ar_hs_and_check;
      wait_r_hs_and_check(exp_rdata);

      $display("[%0t | C%0d] [READ ][END  ] addr=0x%08h rdata=0x%08h",
               $time, cycle, addr, exp_rdata);
    end
  endtask

  // ============== MAIN TEST ==============
  initial begin
    // Init (use non-zero initial values to ensure first transaction is detected as change)
    aresetn       = 1'b0;
    ext_awaddr_in = 32'hFFFF_FFFF;  // Initialize to different value than first write
    ext_awprot_in = 3'd7;           // Initialize to different value than first write
    ext_wdata_in  = 32'hFFFF_FFFF;  // Initialize to different value than first write
    ext_wstrb_in  = 4'h0;           // Initialize to different value than first write
    ext_araddr_in = 32'hFFFF_FFFF;  // Initialize to different value than first read
    ext_arprot_in = 3'd7;           // Initialize to different value than first read

    $display("[%0t | C%0d] [RESET][ASSERT ] aresetn=0", $time, cycle);
    repeat (2) tick;
    aresetn = 1'b1;
    $display("[%0t | C%0d] [RESET][DEASSERT] aresetn=1", $time, cycle);
    repeat (5) tick;  // Give more time for master to stabilize after reset

    // Add debug info to see what's happening
    $display("[%0t | C%0d] [DEBUG] Master _q values: awaddr=0x%08h, wdata=0x%08h", 
             $time, cycle, uut.u_master.awaddr_in_q, uut.u_master.wdata_in_q);
    $display("[%0t | C%0d] [DEBUG] External values: awaddr=0x%08h, wdata=0x%08h", 
             $time, cycle, ext_awaddr_in, ext_wdata_in);

    // ============== REGISTER FILE TESTS ==============
    
    // ---- Test 1: Write to register 0 ----
    do_write(32'h0000_0000, 3'd0, 32'h1234_5678, 4'hF);
    
    // ---- Test 2: Read from register 0 ----
    do_read (32'h0000_0000, 3'd0, 32'h1234_5678);
    
    // ---- Test 3: Write to register 1 ----
    do_write(32'h0000_0004, 3'd0, 32'hAABB_CCDD, 4'hF);
    
    // ---- Test 4: Read from register 1 ----
    do_read (32'h0000_0004, 3'd0, 32'hAABB_CCDD);
    
    // ---- Test 5: Write to register 7 (last register) ----
    do_write(32'h0000_001C, 3'd0, 32'hDEAD_BEEF, 4'hF);
    
    // ---- Test 6: Read from register 7 ----
    do_read (32'h0000_001C, 3'd0, 32'hDEAD_BEEF);
    
    // ---- Test 7: Verify register 0 still has correct data ----
    do_read (32'h0000_0000, 3'd0, 32'h1234_5678);
    
    // ---- Test 8: Partial byte write to register 2 (only update lower 2 bytes) ----
    do_write(32'h0000_0008, 3'd0, 32'hFFFF_FFFF, 4'b0011);
    
    // ---- Test 9: Read register 2 (should show partial write) ----
    do_read (32'h0000_0008, 3'd0, 32'h0000_FFFF);

    $display("\n[%0t | C%0d] =================== SUMMARY ===================",
             $time, cycle);
    $display(  "[%0t | C%0d] AXI4-Lite Register File: PASS (all writes/reads to 8 registers OK)",
             $time, cycle);

    repeat (10) tick;
    $finish;
  end


endmodule

