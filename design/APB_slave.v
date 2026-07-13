// Improved AMBA APB Slave - 8-bit Address & Data
// Signals renamed to match apb_if interface

module apb_slave (
    input wire pclk,
    input wire presetn,           // Active low reset
    input wire [7:0] paddr,
    input wire psel,
    input wire penable,
    input wire pwrite,
    input wire [7:0] pwdata,
    
    output reg pready,
    output reg pslverr,
    output reg [7:0] prdata
);

    // Memory: 256 x 8-bit
    reg [7:0] mem [0:255];

    // State definitions
    parameter [1:0] IDLE   = 2'b00;
    parameter [1:0] SETUP  = 2'b01;
    parameter [1:0] ACCESS = 2'b10;

    reg [1:0] present_state, next_state;

    // State register (active low asynchronous reset)
    always @(posedge pclk or negedge presetn) begin
        if (!presetn)
            present_state <= IDLE;
        else
            present_state <= next_state;
    end

    // Combinational next-state and output logic
    always @(*) begin
        // Default values
        next_state = present_state;
        pready     = 1'b0;
        pslverr    = 1'b0;
        prdata     = 8'b0;

        case (present_state)
            IDLE: begin
                if (psel && !penable) begin
                    next_state = SETUP;
                end
            end

            SETUP: begin
                if (!psel || !penable) begin
                    next_state = IDLE;
                end else begin
                    next_state = ACCESS;
                end
            end

            ACCESS: begin
                if (psel && penable) begin
                    pready  = 1'b1;
                    pslverr = 1'b0;

                    if (pwrite) begin
                        mem[paddr] = pwdata;      // Write
                    end else begin
                        prdata = mem[paddr];      // Read
                    end
                end else begin
                    next_state = IDLE;
                end
            end

            default: begin
                next_state = IDLE;
            end
        endcase
    end

endmodule
