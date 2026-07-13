///////////////////////////////////////////////////////////////////////////////
// File:         tb_top.sv
// Description:  Top-level testbench module. Generates the clock, instantiates
//               the APB interface and the apb_slave DUT, connects the
//               interface to the DUT, publishes the virtual interface to the
//               UVM config_db, and kicks off run_test().
///////////////////////////////////////////////////////////////////////////////
`timescale 1ns/1ps
`include "abp_if.sv"

module tb_top;


  import uvm_pkg::*;
  `include "uvm_macros.svh"

  import apb_pkg::*;


  // Clock generation
  logic pclk;

  initial begin
    pclk = 0;
    forever #5ns pclk = ~pclk;   // 100 MHz
  end

  // APB interface instance
  apb_if apb_vif(.pclk(pclk));


  // initializations

  // Initial reset on the interface (deasserted by the env later if a test
  // exercises a mid-run reset, see algn_test_reg_access)

  initial begin
    apb_vif.preset_n =  0;
    apb_vif.psel     =  0;
    apb_vif.penable  =  0;
    apb_vif.pwrite   =  '0;
    apb_vif.paddr    = '0;
    apb_vif.pwdata   = '0;


    repeat(5) @(posedge pclk);
    apb_vif.preset_n = 1;

  end


  // DUT instantiation - note the DUT's reset port is named "presetn"
  // while the interface/testbench signal is named "preset_n"
  apb_slave dut (
    .pclk    (pclk),
    .presetn (apb_vif.preset_n),
    .psel    (apb_vif.psel),
    .penable (apb_vif.penable),
    .pwrite  (apb_vif.pwrite),
    .paddr   (apb_vif.paddr ),
    .pwdata  (apb_vif.pwdata ),
    .prdata  (apb_vif.prdata ),
    .pready  (apb_vif.pready),
    .pslverr (apb_vif.pslverr)
  );

  initial begin
    uvm_config_db#(virtual apb_if)::set(null, "*", "vif", apb_vif);

    run_test();
  end

// FSDB dumping for Verdi
// In tb_top.sv, replace your FSDB dumping block with:
// In tb_top.sv, REPLACE your current FSDB block with:
// FSDB dumping for Verdi - FIXED for memory array visibility
// FSDB dumping for Verdi - FIXED for memory array visibility
// FSDB dumping for Verdi - FIXED for memory array visibility
// In tb_top.sv, replace the FSDB block with:
// FSDB dumping for Verdi - FIXED for memory array visibility
 // ✅ FIXED FSDB Dumping
 initial begin
    $fsdbDumpfile("waves.fsdb");
    $fsdbDumpvars(0, tb_top);
    $fsdbDumpMDA();
    $fsdbDumpSVA();
    $fsdbDumpon;
    $fsdbDumpvars(0, tb_top.apb_vif);
    // no dumpoff — let it run for the whole test
end
// Debug: Print memory contents after simulation



endmodule
