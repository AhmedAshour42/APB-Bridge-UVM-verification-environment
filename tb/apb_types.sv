`ifndef APB_TYPES
`define APB_TYPES

// -----------------------------------------------------------------------------
// Global Parameters
// -----------------------------------------------------------------------------
`define ADDRESS_WIDTH 8
`define DATA_WIDTH    8

// -----------------------------------------------------------------------------
// Typedefs
// -----------------------------------------------------------------------------

// Virtual interface handle
typedef virtual apb_if vif_if;

// Address and data types
typedef logic [`ADDRESS_WIDTH-1:0] Address_size;
typedef logic [`DATA_WIDTH-1:0]   Data_size;

// APB transfer direction
typedef enum bit {
    APB_READ  = 1'b0,
    APB_WRITE = 1'b1
} Direction;

// APB response status
typedef enum bit {
    ERROR = 1'b1,
    OK    = 1'b0
} Response;

`endif // APB_TYPES
