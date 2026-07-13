///////////////////////////////////////////////////////////////////////////////
// File:         apb_sequencer.sv
// Author:      Cristian Florin Slav
// Date:        2023-08-22
// Description: APB sequencer class.
///////////////////////////////////////////////////////////////////////////////
`ifndef  APB_SEQUENCER_SV
  `define  APB_SEQUENCER_SV

class  apb_sequencer extends uvm_sequencer#(.REQ(item_drv)) implements  apb_reset_handler;

    `uvm_component_utils( apb_sequencer)

    function new(string name = "", uvm_component parent);
      super.new(name, parent);
    endfunction

    virtual function void handle_reset(uvm_phase phase);
      int objections_count;
      stop_sequences();

      objections_count = uvm_test_done.get_objection_count(this);
//Manually drop all objections that this sequencer's sequences raised.
      if(objections_count > 0) begin
        uvm_test_done.drop_objection(this, $sformatf("Dropping %0d objections at reset", objections_count), objections_count);
      end

      start_phase_sequence(phase);
    endfunction

  endclass

// ============================================================
// ADD THIS - Virtual Sequencer
// ============================================================
class apb_virtual_sequencer extends uvm_sequencer;

  apb_sequencer apb_seqr;

  `uvm_component_utils(apb_virtual_sequencer)

  function new(string name = "apb_virtual_sequencer", uvm_component parent = null);
    super.new(name, parent);
  endfunction

endclass

`endif
