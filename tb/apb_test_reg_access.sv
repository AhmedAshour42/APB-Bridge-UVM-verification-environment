///////////////////////////////////////////////////////////////////////////////
// File:         algn_test_reg_access.sv
// Description:  Register access test
///////////////////////////////////////////////////////////////////////////////
`ifndef ALGN_TEST_REG_ACCESS_SV
  `define ALGN_TEST_REG_ACCESS_SV

  class apb_test_reg_access extends apb_test_base;

    `uvm_component_utils(apb_test_reg_access)

    function new(string name = "", uvm_component parent);
      super.new(name, parent);
    endfunction

    virtual task run_phase(uvm_phase phase);
      apb_virtual_seq_reg_access vseq;

      phase.raise_objection(this, "TEST_DONE");

      // Create virtual sequence
      vseq = apb_virtual_seq_reg_access::type_id::create("vseq");

      // Start on VIRTUAL SEQUENCER (not APB sequencer)
      vseq.start(env.virtual_seqr);

      `uvm_info("DEBUG", "Test complete", UVM_LOW)


      phase.drop_objection(this, "TEST_DONE");
    endtask

  endclass

`endif
