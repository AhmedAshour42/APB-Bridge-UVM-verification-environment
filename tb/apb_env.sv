///////////////////////////////////////////////////////////////////////////////
// File:         algn_env.sv
// Description:  Aligner verification environment
///////////////////////////////////////////////////////////////////////////////
`ifndef ALGN_ENV_SV
  `define ALGN_ENV_SV

  class apb_env extends uvm_env;

    //APB agent handler
    apb_agent apb_agent_h;

    // ADD THIS - Virtual sequencer handler
    apb_virtual_sequencer virtual_seqr;

    `uvm_component_utils(apb_env)

    function new(string name = "", uvm_component parent);
      super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
      super.build_phase(phase);

      apb_agent_h = apb_agent::type_id::create("apb_agent_h", this);

      // ADD THIS - Create virtual sequencer
      virtual_seqr = apb_virtual_sequencer::type_id::create("virtual_seqr", this);
    endfunction

    // ADD THIS - Connect phase
    virtual function void connect_phase(uvm_phase phase);
      super.connect_phase(phase);

      // Connect APB sequencer to virtual sequencer
      virtual_seqr.apb_seqr = apb_agent_h.sequencer;
    endfunction

  endclass

`endif
