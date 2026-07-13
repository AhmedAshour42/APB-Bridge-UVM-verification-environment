`ifndef APB_SEQUENCES_SV
`define APB_SEQUENCES_SV

// =============================================================================
// Shared Queue for Address Storage (accessible across sequences)
// =============================================================================

// Static queue: stores addresses written by write_all_mem, read by read_all_mem
Address_size written_addresses[$];

// =============================================================================
// SECTION 1: Basic Sequences
// =============================================================================

// -----------------------------------------------------------------------------
// Simple Sequence: Single Write then Read at address 0x8
// -----------------------------------------------------------------------------
class apb_sequence_simple extends uvm_sequence#(.REQ(item_drv));

    item_drv item;

    `uvm_object_utils(apb_sequence_simple)

    function new(string name = "apb_sequence_simple");
        super.new(name);
        item = item_drv::type_id::create("item");
    endfunction : new

    virtual task body();
        // Write transaction
        start_item(item);
        assert(item.randomize() with {
            address == 'h8;
            dir     == APB_WRITE;
            data    == 'h87;
        });
        finish_item(item);

        // Read transaction
        start_item(item);
        assert(item.randomize() with {
            address == 'h8;
            dir     == APB_READ;
        });
        finish_item(item);
    endtask : body

endclass : apb_sequence_simple

// -----------------------------------------------------------------------------
// Write All Memory Sequence: Writes 50 random locations, stores addresses
// -----------------------------------------------------------------------------
class apb_sequence_write_all_mem extends uvm_sequence#(.REQ(item_drv));

    item_drv item;

    rand Address_size address;
    rand Data_size    data;

    // Constraints on address and data (8-bit data width)
    constraint c_address {
        address inside {[0:255]};  // 8-bit addressable memory
    }

    constraint c_data {
        data inside {[0:255]};  // 8-bit data (0 to 255, 0x00 to 0xFF)
    }

    `uvm_object_utils(apb_sequence_write_all_mem)

    function new(string name = "apb_sequence_write_all_mem");
        super.new(name);
        item = item_drv::type_id::create("item");
    endfunction : new

    virtual task pre_body();
        // Clear the shared queue before starting new writes
        written_addresses.delete();
    endtask : pre_body

    virtual task body();
        repeat (256) begin
            // Randomize local address and data
            if (!this.randomize()) begin
                `uvm_fatal("RAND_FAIL", "Randomization failed in apb_sequence_write_all_mem")
            end

            // STORE address in queue for later read verification
            written_addresses.push_back(address);

            // Execute write transaction
            `uvm_do_with(item, {
                item.address == local::address;
                item.dir     == APB_WRITE;
                item.data    == local::data;
            })

            `uvm_info("WRITE_ALL", $sformatf("Wrote addr=0x%02h, data=0x%02h | Queue size=%0d",
                      address, data, written_addresses.size()), UVM_MEDIUM)
        end

        `uvm_info("WRITE_ALL", $sformatf("Total addresses stored: %0d", written_addresses.size()), UVM_LOW)
    endtask : body

endclass : apb_sequence_write_all_mem

// -----------------------------------------------------------------------------
// Read All Memory Sequence: Reads back the SAME addresses written previously
// -----------------------------------------------------------------------------
class apb_sequence_read_all_mem extends uvm_sequence#(.REQ(item_drv));

    item_drv item;

    `uvm_object_utils(apb_sequence_read_all_mem)

    function new(string name = "apb_sequence_read_all_mem");
        super.new(name);
        item = item_drv::type_id::create("item");
    endfunction : new

    virtual task body();
        Address_size addr_to_read;
        int          queue_size;

           queue_size = written_addresses.size();

        if (queue_size == 0) begin
            `uvm_warning("READ_ALL", "No addresses in queue! Run write_all_mem first.")
            return;
        end

        `uvm_info("READ_ALL", $sformatf("Reading back %0d addresses from queue", queue_size), UVM_LOW)

        // Read back each address from the queue (same order as written)
        foreach (written_addresses[i]) begin
            addr_to_read = written_addresses[i];

            `uvm_do_with(item, {
                item.address == addr_to_read;
                item.dir     == APB_READ;
            })

            `uvm_info("READ_ALL", $sformatf("Read addr=0x%02h from queue [%0d/%0d]",
                      addr_to_read, i+1, queue_size), UVM_MEDIUM)
        end
    endtask : body

endclass : apb_sequence_read_all_mem

// -----------------------------------------------------------------------------
// Read All Memory Sequence (Reverse Order): Reads back in reverse
// -----------------------------------------------------------------------------
class apb_sequence_read_all_mem_reverse extends uvm_sequence#(.REQ(item_drv));

    item_drv item;

    `uvm_object_utils(apb_sequence_read_all_mem_reverse)

    function new(string name = "apb_sequence_read_all_mem_reverse");
        super.new(name);
        item = item_drv::type_id::create("item");
    endfunction : new

    virtual task body();
        Address_size addr_to_read;
        int          queue_size;

        queue_size = written_addresses.size();

        if (queue_size == 0) begin
            `uvm_warning("READ_ALL_REV", "No addresses in queue! Run write_all_mem first.")
            return;
        end

        `uvm_info("READ_ALL_REV", $sformatf("Reading back %0d addresses in REVERSE order", queue_size), UVM_LOW)

        // Read back in reverse order (last written first)
        for (int i = queue_size - 1; i >= 0; i--) begin
            addr_to_read = written_addresses[i];

            `uvm_do_with(item, {
                item.address == addr_to_read;
                item.dir     == APB_READ;
            })

            `uvm_info("READ_ALL_REV", $sformatf("Read addr=0x%02h from queue [%0d/%0d]",
                      addr_to_read, queue_size - i, queue_size), UVM_MEDIUM)
        end
    endtask : body

endclass : apb_sequence_read_all_mem_reverse

// -----------------------------------------------------------------------------
// Random Sequence: Random mix of reads and writes
// -----------------------------------------------------------------------------
class apb_sequence_random extends uvm_sequence#(.REQ(item_drv));

    item_drv item;

    `uvm_object_utils(apb_sequence_random)

    function new(string name = "apb_sequence_random");
        super.new(name);
        item = item_drv::type_id::create("item");
    endfunction : new

    virtual task body();
        repeat (10) begin
            `uvm_do(item)  // Fully randomized: random address, dir, data
        end
    endtask : body

endclass : apb_sequence_random

// =============================================================================
// SECTION 2: Virtual Sequence — Write-All → Read-All → Random → Reset
// =============================================================================

class apb_virtual_seq_reg_access extends uvm_sequence;

    `uvm_object_utils(apb_virtual_seq_reg_access)
    `uvm_declare_p_sequencer(apb_virtual_sequencer)

    // Sequence handles
apb_sequence_simple      simple_seq;
    apb_sequence_write_all_mem      write_all_seq;
    apb_sequence_read_all_mem       read_all_seq;
    apb_sequence_read_all_mem_reverse read_all_rev_seq;
    apb_sequence_random             random_seq;

    function new(string name = "apb_virtual_seq_reg_access");
        super.new(name);
    endfunction : new

    virtual task body();
        vif_if vif;

        // Get virtual interface for reset control
        apb_agent parent;
        if (!$cast(parent, p_sequencer.apb_seqr.get_parent())) begin
            `uvm_fatal("CAST_FAIL", "Cannot get agent from apb_seqr")
        end
        vif = parent.agent_config.get_vif();

        // Create sequences
        simple_seq         =  apb_sequence_simple::type_id::create("simple_seq");
        write_all_seq      = apb_sequence_write_all_mem::type_id::create("write_all_seq");
        read_all_seq       = apb_sequence_read_all_mem::type_id::create("read_all_seq");
        read_all_rev_seq   = apb_sequence_read_all_mem_reverse::type_id::create("read_all_rev_seq");
        random_seq         = apb_sequence_random::type_id::create("random_seq");


        // ---------------------------------------------------------------------
        // PHASE 1: Write all memory locations (stores addresses in queue)
        // ---------------------------------------------------------------------
        `uvm_info(get_name(), "========== PHASE 1: simple seq ==========", UVM_LOW)
        simple_seq.start(p_sequencer.apb_seqr);
        `uvm_info(get_name(), "PHASE 1 complete", UVM_LOW)



        // ---------------------------------------------------------------------
        // PHASE 2: Write all memory locations (stores addresses in queue)
        // ---------------------------------------------------------------------
        `uvm_info(get_name(), "========== PHASE 1: WRITE ALL MEM ==========", UVM_LOW)
        write_all_seq.start(p_sequencer.apb_seqr);
        `uvm_info(get_name(), "PHASE 2 complete", UVM_LOW)

        // ---------------------------------------------------------------------
        // PHASE 2: Read back SAME addresses (forward order)
        // ---------------------------------------------------------------------
        `uvm_info(get_name(), "========== PHASE 2: READ ALL MEM (FORWARD) ==========", UVM_LOW)
        read_all_seq.start(p_sequencer.apb_seqr);
        `uvm_info(get_name(), "PHASE 2 complete", UVM_LOW)

        // ---------------------------------------------------------------------
        // PHASE 3: Read back SAME addresses (reverse order)
        // ---------------------------------------------------------------------
        `uvm_info(get_name(), "========== PHASE 3: READ ALL MEM (REVERSE) ==========", UVM_LOW)
        read_all_rev_seq.start(p_sequencer.apb_seqr);
        `uvm_info(get_name(), "PHASE 3 complete", UVM_LOW)
        // ---------------------------------------------------------------------
`uvm_info(get_name(), "========== MID-TRANSACTION RESET TEST ==========", UVM_LOW)

fork
    begin : run_seq
        write_all_seq.start(p_sequencer.apb_seqr);
        `uvm_info(get_name(), "write_all_seq finished normally", UVM_LOW)
    end
    begin : inject_reset
        // Let a couple of transactions get partway through first
        #3;
        repeat (7) @(vif.drv_cb);
        `uvm_info(get_name(), "Asserting preset_n LOW mid-transaction", UVM_LOW)
        vif.drv_cb.preset_n <= 1'b0;
        repeat (10) @(vif.drv_cb);
         vif.drv_cb.preset_n  <= 1'b1;
        `uvm_info(get_name(), "preset_n released", UVM_LOW)
    end
join

`uvm_info(get_name(), "MID-TRANSACTION RESET TEST complete", UVM_LOW)








        // ---------------------------------------------------------------------
        // PHASE 4: Random read/write mix
        // ---------------------------------------------------------------------
        `uvm_info(get_name(), "========== PHASE 4: RANDOM ACCESS ==========", UVM_LOW)
        random_seq.start(p_sequencer.apb_seqr);
        `uvm_info(get_name(), "PHASE 4 complete", UVM_LOW)


        // ---------------------------------------------------------------------
// PHASE: MID-TRANSACTION RESET TEST
// Fork the reset assertion concurrently with an in-flight sequence,
// so reset lands while the driver is mid-transfer instead of idle.



    endtask : body

endclass : apb_virtual_seq_reg_access

`endif // APB_SEQUENCES_SV
