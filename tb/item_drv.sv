`ifndef ITEM_DRV_SV
`define ITEM_DRV_SV

class item_drv extends item_base;

    // -------------------------------------------------------------------------
    // Randomizable Fields
    // -------------------------------------------------------------------------
    rand int unsigned pre_drive_delay;
    rand int unsigned post_drive_delay;

    // -------------------------------------------------------------------------
    // Constraints
    // -------------------------------------------------------------------------
    constraint c_pre_drive_delay {
        pre_drive_delay inside {[1:5]};
    }

    constraint c_post_drive_delay {
        post_drive_delay inside {[1:5]};
    }

    // -------------------------------------------------------------------------
    // UVM Macros
    // -------------------------------------------------------------------------
    `uvm_object_utils_begin(item_drv)
        `uvm_field_int(pre_drive_delay,  UVM_ALL_ON)
        `uvm_field_int(post_drive_delay, UVM_ALL_ON)
    `uvm_object_utils_end

    // -------------------------------------------------------------------------
    // Constructor
    // -------------------------------------------------------------------------
    function new(string name = "item_drv");
        super.new(name);
    endfunction : new

    // -------------------------------------------------------------------------
    // Convert to String
    // -------------------------------------------------------------------------
    virtual function string convert2string();
        string result;

        // Get base fields: Direction, Address, Data
        result = super.convert2string();

        // Append driver-specific delays only
        result = $sformatf("%s | Pre_drive_delay: %0d | Post_drive_delay: %0d",
                           result, pre_drive_delay, post_drive_delay);

        return result;
    endfunction : convert2string

endclass : item_drv

`endif // ITEM_DRV_SV
