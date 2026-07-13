`ifndef ITEM_BASE_SV
`define ITEM_BASE_SV

class item_base extends uvm_sequence_item;

    // -------------------------------------------------------------------------
    // Randomizable Fields
    // -------------------------------------------------------------------------
    rand Address_size address;
    rand Direction    dir;
    rand Data_size    data;

    // -------------------------------------------------------------------------
    // Constraints
    // -------------------------------------------------------------------------
    // Add constraints here if needed
    // constraint c_addr { address inside {[0:32'hFFFF_FFFF]}; }

    // -------------------------------------------------------------------------
    // UVM Macros
    // -------------------------------------------------------------------------
    `uvm_object_utils_begin(item_base)
        `uvm_field_int(address, UVM_ALL_ON)
        `uvm_field_enum(Direction, dir, UVM_ALL_ON)
        `uvm_field_int(data, UVM_ALL_ON)
    `uvm_object_utils_end

    // -------------------------------------------------------------------------
    // Constructor
    // -------------------------------------------------------------------------
    function new(string name = "item_base");
        super.new(name);
    endfunction : new

    // -------------------------------------------------------------------------
    // Convert to String
    // -------------------------------------------------------------------------
    virtual function string convert2string();
        string s;
        s = $sformatf("Direction: %s | Address: 0x%0h | Data: 0x%0h",
                      dir.name(), address, data);
        return s;
    endfunction : convert2string




endclass : item_base

`endif // ITEM_BASE_SV
