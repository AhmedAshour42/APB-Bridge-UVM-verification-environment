`ifndef APB_PKG
`define APB_PKG


package apb_pkg;

    // -------------------------------------------------------------------------
    // UVM Imports & Macros
    // -------------------------------------------------------------------------
    import uvm_pkg::*;
    `include "uvm_macros.svh"

    // -------------------------------------------------------------------------
    // Package Includes
    // -------------------------------------------------------------------------
    // Types must be included before components that use them
    `include "apb_types.sv"
     `include "apb_reset_handler.sv"
    `include "item_base.sv"
    `include "item_drv.sv"
    `include "item_mon.sv"
    `include "abp_config.sv"
    `include "apb_driver.sv"
    `include "apb_mon.sv"
       `include "apb_sequencer.sv"
     `include "apb_cov.sv"

       `include "apb_agent.sv"
       `include "apb_env.sv"
       `include "apb_sequences.sv"
       `include "apb_base_test.sv"
        `include "apb_test_reg_access.sv"





    // Interface is typically included in the top-level testbench, not the pkg
    // `include "apb_if.sv"

endpackage : apb_pkg

`endif // APB_PKG
