`ifndef APB_AGENT_SV
`define APB_AGENT_SV

class apb_agent extends uvm_agent implements apb_reset_handler;

    // -------------------------------------------------------------------------
    // Handles
    // -------------------------------------------------------------------------
    apb_config    agent_config;
     apb_sequencer sequencer;
    apb_driver    driver;

     apb_monitor   monitor;
     apb_coverage  coverage;

    // -------------------------------------------------------------------------
    // UVM Macros
    // -------------------------------------------------------------------------
    `uvm_component_utils(apb_agent)

    // -------------------------------------------------------------------------
    // Constructor
    // -------------------------------------------------------------------------
    function new(string name = "apb_agent", uvm_component parent = null);
        super.new(name, parent);
    endfunction : new

    // -------------------------------------------------------------------------
    // Build Phase
    // -------------------------------------------------------------------------
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        agent_config = apb_config::type_id::create("agent_config", this);
        monitor = apb_monitor::type_id::create("monitor", this);

        if (agent_config.get_has_coverage()) begin
            coverage = apb_coverage::type_id::create("coverage", this);
        end

        if (agent_config.get_active_passive() == UVM_ACTIVE) begin
            driver    = apb_driver::type_id::create("driver", this);
            sequencer = apb_sequencer::type_id::create("sequencer", this);
        end
    endfunction : build_phase

    // -------------------------------------------------------------------------
    // Connect Phase
    // -------------------------------------------------------------------------
    virtual function void connect_phase(uvm_phase phase);
        vif_if vif;
        string vif_name = "vif";

        super.connect_phase(phase);

        if (!uvm_config_db#(vif_if)::get(this, "", vif_name, vif)) begin
            `uvm_fatal("APB_NO_VIF", $sformatf("Could not get APB virtual interface \"%s\" from config_db", vif_name))
        end
        else begin
            agent_config.set_vif(vif);
        end

         monitor.agent_config = agent_config;

        if (agent_config.get_has_coverage()) begin
            coverage.agent_config = agent_config;
            monitor.output_port.connect(coverage.port_item);
        end

        if (agent_config.get_active_passive() == UVM_ACTIVE) begin
            driver.seq_item_port.connect(sequencer.seq_item_export);
            driver.agent_config = agent_config;
        end
    endfunction : connect_phase

    // -------------------------------------------------------------------------
    // Run Phase: Reset Monitor Loop
    // -------------------------------------------------------------------------
    virtual task run_phase(uvm_phase phase);
        forever begin
            wait_reset_start();   // Block until preset_n goes LOW
            handle_reset(phase);  // Reset all reset-capable children
            wait_reset_end();     // Block until preset_n goes HIGH
        end
    endtask : run_phase

    // -------------------------------------------------------------------------
    // Reset Tasks
    // -------------------------------------------------------------------------
    protected virtual task wait_reset_start();
        agent_config.wait_reset_start();
    endtask : wait_reset_start

    protected virtual task wait_reset_end();
        agent_config.wait_reset_end();
    endtask : wait_reset_end

    // -------------------------------------------------------------------------
    // Reset Handler: Propagates to all children implementing apb_reset_handler
    // -------------------------------------------------------------------------
    virtual function void handle_reset(uvm_phase phase);
        uvm_component children[$];

        get_children(children);

        foreach (children[idx]) begin
            apb_reset_handler reset_handler;

            if ($cast(reset_handler, children[idx])) begin
                reset_handler.handle_reset(phase);
                `uvm_info("APB_AGENT", $sformatf("Called handle_reset on %s", children[idx].get_name()), UVM_LOW)
            end
        end
    endfunction : handle_reset

endclass : apb_agent

`endif // APB_AGENT_SV
