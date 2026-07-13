
`ifndef ALGN_TEST_BASE_SV
  `define ALGN_TEST_BASE_SV

  class apb_test_base extends uvm_test;

    //Environment instance
   apb_env env;

    `uvm_component_utils(apb_test_base)

    function new(string name = "", uvm_component parent);
      super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
      super.build_phase(phase);

      env = apb_env::type_id::create("env", this);
    endfunction

  endclass

`endif
