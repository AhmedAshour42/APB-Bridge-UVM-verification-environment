`ifndef APB_DRIVER_SV
`define APB_DRIVER_SV

class apb_driver extends uvm_driver#(.REQ(item_drv)) implements apb_reset_handler;

    // -------------------------------------------------------------------------
    // Handles
    // -------------------------------------------------------------------------
    apb_config agent_config;
    protected process process_drive;

    // -------------------------------------------------------------------------
    // UVM Macros
    // -------------------------------------------------------------------------
    `uvm_component_utils(apb_driver)

    // -------------------------------------------------------------------------
    // Constructor
    // -------------------------------------------------------------------------
    function new(string name = "apb_driver", uvm_component parent = null);
        super.new(name, parent);
    endfunction : new

    // -------------------------------------------------------------------------
    // Run Phase
    // -------------------------------------------------------------------------
// In apb_driver.run_phase()
    virtual task run_phase(uvm_phase phase);
      forever begin
        fork
          begin
            wait_reset_end();
            drive_all_transactions();

            disable fork;
          end
        join
      end
    endtask

    // -------------------------------------------------------------------------
    // Drive All Transactions
    // -------------------------------------------------------------------------
    protected virtual task drive_all_transactions();
        process_drive = process::self();  // Save handle for kill() during reset

        forever begin
            item_drv item;

            // Get item from sequencer
            seq_item_port.get_next_item(item);

            `uvm_info("APB_DRV", $sformatf("Driving: %s", item.convert2string()), UVM_LOW)

            // Drive item on bus
            drive_one_item(item);

            // Tell sequencer we're done
            seq_item_port.item_done();
        end
    endtask : drive_all_transactions

    // -------------------------------------------------------------------------
    // Drive One Item
    // -------------------------------------------------------------------------
    protected virtual task drive_one_item(item_drv item);
        vif_if vif = agent_config.get_vif();

        // Pre-drive delay
        repeat (item.pre_drive_delay) @(vif.drv_cb);

        // Setup phase
        vif.drv_cb.psel    <= 1'b1;
        vif.drv_cb.pwrite  <= bit'(item.dir);
        vif.drv_cb.paddr   <= item.address;
        vif.drv_cb.penable <= 1'b0;

        if (item.dir == APB_WRITE) begin
            vif.drv_cb.pwdata <= item.data;
        end

        // Access phase
        @(vif.drv_cb);
        vif.drv_cb.penable <= 1'b1;

        // Wait for pready
        while (vif.drv_cb.pready !== 1'b1) begin
            @(vif.drv_cb);
        end

        // Complete: Deassert all signals
        vif.drv_cb.psel    <= 1'b0;
        vif.drv_cb.penable <= 1'b0;
        vif.drv_cb.pwrite  <= 1'b0;
        vif.drv_cb.paddr   <= '0;
        vif.drv_cb.pwdata  <= '0;

        // Post-drive delay
        repeat (item.post_drive_delay) @(vif.drv_cb);
    endtask : drive_one_item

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
    // Handle Reset
    // -------------------------------------------------------------------------
    virtual function void handle_reset(uvm_phase phase);
        vif_if vif = agent_config.get_vif();

        // Kill the driving process
        if (process_drive != null) begin
            process_drive.kill();
            process_drive = null;
        end

        // Zero all APB signals
        vif.drv_cb.psel    <= 1'b0;
        vif.drv_cb.penable <= 1'b0;
        vif.drv_cb.pwrite  <= 1'b0;
        vif.drv_cb.paddr   <= '0;
        vif.drv_cb.pwdata  <= '0;
    endfunction : handle_reset

endclass : apb_driver

`endif // APB_DRIVER_SV
