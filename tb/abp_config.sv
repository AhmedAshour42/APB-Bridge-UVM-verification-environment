`ifndef APB_CONFIG_SV
`define APB_CONFIG_SV

class apb_config extends uvm_component;

    // -------------------------------------------------------------------------
    // UVM Macros
    // -------------------------------------------------------------------------
    `uvm_component_utils(apb_config)

    // -------------------------------------------------------------------------
    // Local Fields
    // -------------------------------------------------------------------------
    local vif_if                   vif;
    local bit                      has_checks;
    local bit                      has_coverage;
    local uvm_active_passive_enum  active_passive;

    // Number of clock cycles after which an APB transfer is considered
    // stuck and an error is triggered
    local int unsigned             stuck_threshold;

    // -------------------------------------------------------------------------
    // Constructor
    // -------------------------------------------------------------------------
    function new(string name = "apb_config", uvm_component parent = null);
        super.new(name, parent);
        active_passive  = UVM_ACTIVE;
        has_coverage    = 1'b1;
        has_checks      = 1'b1;
        stuck_threshold = 5;
    endfunction : new

    // -------------------------------------------------------------------------
    // Virtual Interface: Getter
    // -------------------------------------------------------------------------
    virtual function vif_if get_vif();
        return vif;
    endfunction : get_vif

    // -------------------------------------------------------------------------
    // Virtual Interface: Setter
    // -------------------------------------------------------------------------
    virtual function void set_vif(vif_if value);
        if (vif == null) begin
            vif = value;
            set_has_checks(get_has_checks());
        end
        else begin
            `uvm_fatal("CONFIG_ERR", "Trying to set the APB virtual interface more than once")
        end
    endfunction : set_vif

    // -------------------------------------------------------------------------
    // Active/Passive: Getter
    // -------------------------------------------------------------------------
    virtual function uvm_active_passive_enum get_active_passive();
        return active_passive;
    endfunction : get_active_passive

    // -------------------------------------------------------------------------
    // Active/Passive: Setter
    // -------------------------------------------------------------------------
    virtual function void set_active_passive(uvm_active_passive_enum value);
        active_passive = value;
    endfunction : set_active_passive

    // -------------------------------------------------------------------------
    // Coverage: Getter
    // -------------------------------------------------------------------------
    virtual function bit get_has_coverage();
        return has_coverage;
    endfunction : get_has_coverage

    // -------------------------------------------------------------------------
    // Coverage: Setter
    // -------------------------------------------------------------------------
    virtual function void set_has_coverage(bit value);
        has_coverage = value;
    endfunction : set_has_coverage

    // -------------------------------------------------------------------------
    // Checks: Getter
    // -------------------------------------------------------------------------
    virtual function bit get_has_checks();
        return has_checks;
    endfunction : get_has_checks

    // -------------------------------------------------------------------------
    // Checks: Setter
    // -------------------------------------------------------------------------
    virtual function void set_has_checks(bit value);
        has_checks = value;

        if (vif != null) begin
            vif.has_checks = has_checks;
        end
    endfunction : set_has_checks

    // -------------------------------------------------------------------------
    // Stuck Threshold: Getter
    // -------------------------------------------------------------------------
    virtual function int unsigned get_stuck_threshold();
        return stuck_threshold;
    endfunction : get_stuck_threshold

    // -------------------------------------------------------------------------
    // Stuck Threshold: Setter
    // -------------------------------------------------------------------------
    virtual function void set_stuck_threshold(int unsigned value);
        if (value <= 2) begin
            `uvm_error("CONFIG_ERR", $sformatf("Tried to set stuck_threshold to %0d, but minimum APB transfer length is 2", value))
        end
        stuck_threshold = value;
    endfunction : set_stuck_threshold

    // -------------------------------------------------------------------------
    // UVM Phases
    // -------------------------------------------------------------------------
    virtual function void start_of_simulation_phase(uvm_phase phase);
        super.start_of_simulation_phase(phase);

        if (get_vif() == null) begin
            `uvm_fatal("CONFIG_ERR", "APB virtual interface not configured at 'start_of_simulation' phase")
        end
        else begin
            `uvm_info("APB_CONFIG", "APB virtual interface configured at 'start_of_simulation' phase", UVM_DEBUG)
        end
    endfunction : start_of_simulation_phase

    // -------------------------------------------------------------------------
    // Run Phase: Monitor has_checks integrity
    // -------------------------------------------------------------------------
    virtual task run_phase(uvm_phase phase);
        forever begin
            @(vif.has_checks);

            if (vif.has_checks != get_has_checks()) begin
                `uvm_error("CONFIG_ERR", $sformatf("Cannot change 'has_checks' from APB interface directly - use %s.set_has_checks()", get_full_name()))
            end
        end
    endtask : run_phase

    // -------------------------------------------------------------------------
    // Reset Tasks
    // -------------------------------------------------------------------------
    virtual task wait_reset_start();
        if (vif.preset_n !== 0) begin
            @(negedge vif.preset_n);
        end
    endtask : wait_reset_start

    virtual task wait_reset_end();
        while (vif.preset_n == 0) begin
            @(posedge vif.pclk);
        end
    endtask : wait_reset_end

endclass : apb_config

`endif // APB_CONFIG_SV
