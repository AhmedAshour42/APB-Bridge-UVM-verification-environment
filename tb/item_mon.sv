`ifndef ITEM_MON_SV
`define ITEM_MON_SV

class item_mon extends item_base;

    // -------------------------------------------------------------------------
    // Randomizable Fields
    // -------------------------------------------------------------------------
    rand int unsigned length;

    // -------------------------------------------------------------------------
    // Non-Randomizable Fields
    // -------------------------------------------------------------------------
    Response          response;
    int unsigned      prev_item_delay;

    // -------------------------------------------------------------------------
    // UVM Macros
    // -------------------------------------------------------------------------
    `uvm_object_utils_begin(item_mon)
        `uvm_field_enum(Response, response, UVM_ALL_ON)
        `uvm_field_int(length, UVM_ALL_ON)
        `uvm_field_int(prev_item_delay, UVM_ALL_ON | UVM_NOPACK)
    `uvm_object_utils_end

    // -------------------------------------------------------------------------
    // Constructor
    // -------------------------------------------------------------------------
    function new(string name = "item_mon");
        super.new(name);
    endfunction : new

    // -------------------------------------------------------------------------
    // Convert to String
    // -------------------------------------------------------------------------
    virtual function string convert2string();
        string result;

        result = super.convert2string();

        result = $sformatf("%s | Response: %s | Length: %0d | Prev_item_delay: %0d",
                           result, response.name(), length, prev_item_delay);

        return result;
    endfunction : convert2string

endclass : item_mon

`endif // ITEM_MON_SV
