`ifndef APB_MONITOR_SV
`define APB_MONITOR_SV

class apb_monitor extends uvm_monitor implements apb_reset_handler;

    // -------------------------------------------------------------------------
    // Handles
    // -------------------------------------------------------------------------
    apb_config agent_config;
    uvm_analysis_port#(item_mon) output_port;
    protected process process_collect;

    // -------------------------------------------------------------------------
    // UVM Macros
    // -------------------------------------------------------------------------
    `uvm_component_utils(apb_monitor)

    // -------------------------------------------------------------------------
    // Constructor
    // -------------------------------------------------------------------------
    function new(string name = "apb_monitor", uvm_component parent = null);
        super.new(name, parent);
        output_port = new("output_port", this);
    endfunction : new

    // -------------------------------------------------------------------------
    // Run Phase
    // -------------------------------------------------------------------------

    virtual task run_phase(uvm_phase phase);
      forever begin
        fork
          begin
            wait_reset_end();
            collect_all();
            disable fork;
          end
        join
      end
    endtask

    // -------------------------------------------------------------------------
    // Collect All Transactions
    // -------------------------------------------------------------------------
    protected virtual task collect_all();
        process_collect = process::self();

        forever begin
            item_mon item;
            vif_if vif = agent_config.get_vif();

            item = item_mon::type_id::create("item");
            item.prev_item_delay = 0;

            // Wait for transfer start (psel=1)
            while (vif.mon_cb.psel !== 1'b1) begin
                @(vif.mon_cb);
                item.prev_item_delay++;
            end

            `uvm_info("MON_START", $sformatf("Transaction START | PSEL=1 | prev_item_delay=%0d",
                      item.prev_item_delay), UVM_MEDIUM)

            // Capture setup phase
            item.address = vif.mon_cb.paddr;
            item.dir     = Direction'(vif.mon_cb.pwrite);
            item.length  = 1;

            `uvm_info("MON_SETUP", $sformatf("SETUP phase | addr=0x%0h | dir=%s",
                      item.address, item.dir.name()), UVM_MEDIUM)

            // Move to access phase
            @(vif.mon_cb);
            item.length++;

            // Capture write data
            if (item.dir == APB_WRITE) begin
                item.data = vif.mon_cb.pwdata;
                `uvm_info("MON_WDATA", $sformatf("WRITE data captured | pwdata=0x%0h",
                          item.data), UVM_MEDIUM)
            end

            // Wait for pready
            while (vif.mon_cb.pready !== 1'b1) begin
                @(vif.mon_cb);
                item.length++;

                `uvm_info("MON_WAIT", $sformatf("Waiting for PREADY | length=%0d",
                          item.length), UVM_HIGH)

                // Stuck check
                if (agent_config.get_has_checks()) begin
                    if (item.length >= agent_config.get_stuck_threshold()) begin
                        `uvm_error("STUCK", $sformatf("Transfer stuck for %0d cycles (threshold=%0d)",
                                  item.length, agent_config.get_stuck_threshold()))
                    end
                end
            end

            // Capture response
            item.response = Response'(vif.mon_cb.pslverr);
            `uvm_info("MON_RESP", $sformatf("PREADY=1 | response=%s | pslverr=%b",
                      item.response.name(), vif.mon_cb.pslverr), UVM_MEDIUM)

            // Capture read data
            if (item.dir == APB_READ) begin
                item.data = vif.mon_cb.prdata;
                `uvm_info("MON_RDATA", $sformatf("READ data captured | prdata=0x%0h",
                          item.data), UVM_MEDIUM)
            end

            // Send to scoreboard/coverage
            output_port.write(item);

            `uvm_info("MON_DONE", $sformatf("Transaction DONE | %s", item.convert2string()), UVM_LOW)

            // Wait for psel to drop
            @(vif.mon_cb);
               @(vif.mon_cb);
        end
    endtask : collect_all

    // -------------------------------------------------------------------------
    // Reset Tasks
    // -------------------------------------------------------------------------
    protected virtual task wait_reset_end();
        agent_config.wait_reset_end();
    endtask : wait_reset_end

    // -------------------------------------------------------------------------
    // Handle Reset
    // -------------------------------------------------------------------------
    virtual function void handle_reset(uvm_phase phase);
        `uvm_info("MON_RESET", "Reset detected - killing collection process", UVM_LOW)
        if (process_collect != null) begin
            process_collect.kill();
            process_collect = null;
        end
    endfunction : handle_reset

endclass : apb_monitor

`endif // APB_MONITOR_SV
