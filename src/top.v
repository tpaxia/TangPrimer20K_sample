// =============================================================================
// Tang Primer 20K Dock - LED Blink + UART TX Demo
//
// Blinks 6 dock LEDs in a binary counter pattern.
// Sends "Hello from Tang Primer 20K!" over UART at 115200 baud every ~2 sec.
// Button S0 (T10) acts as active-low reset.
// =============================================================================

module top (
    input  wire       clk,       // 27 MHz
    input  wire       rst_n,     // Active low, button S0
    output wire [5:0] led,       // 6 dock LEDs, active low
    output wire       uart_tx,   // UART transmit
    input  wire       uart_rx    // UART receive (unused, mapped for completeness)
);

// =============================================================================
// LED Blink
// =============================================================================

reg [25:0] blink_cnt;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
        blink_cnt <= 26'd0;
    else
        blink_cnt <= blink_cnt + 1'd1;
end

// LEDs are active low: invert so lit = counter bit high
assign led = ~blink_cnt[25:20];

// =============================================================================
// UART TX - 115200 8N1
// =============================================================================

localparam CLK_FREQ  = 27_000_000;
localparam BAUD_RATE = 115200;
localparam BAUD_DIV  = CLK_FREQ / BAUD_RATE; // 234

// TX state machine
localparam TX_IDLE  = 2'd0;
localparam TX_START = 2'd1;
localparam TX_DATA  = 2'd2;
localparam TX_STOP  = 2'd3;

reg [1:0] tx_state;
reg [7:0] baud_cnt;
reg [2:0] bit_idx;
reg [7:0] tx_shift;
reg       tx_out;

wire baud_tick = (baud_cnt == BAUD_DIV - 1);

// Driven by message controller
reg       tx_start;
reg [7:0] tx_data;
wire      tx_busy = (tx_state != TX_IDLE);

assign uart_tx = tx_out;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        tx_state <= TX_IDLE;
        tx_out   <= 1'b1;
        baud_cnt <= 8'd0;
        bit_idx  <= 3'd0;
        tx_shift <= 8'd0;
    end else begin
        case (tx_state)
            TX_IDLE: begin
                tx_out   <= 1'b1;
                baud_cnt <= 8'd0;
                if (tx_start) begin
                    tx_state <= TX_START;
                    tx_out   <= 1'b0;           // start bit
                    tx_shift <= tx_data;
                    bit_idx  <= 3'd0;
                end
            end
            TX_START: begin
                if (baud_tick) begin
                    baud_cnt <= 8'd0;
                    tx_state <= TX_DATA;
                    tx_out   <= tx_shift[0];    // first data bit
                    tx_shift <= {1'b0, tx_shift[7:1]};
                end else begin
                    baud_cnt <= baud_cnt + 1'd1;
                end
            end
            TX_DATA: begin
                if (baud_tick) begin
                    baud_cnt <= 8'd0;
                    if (bit_idx == 3'd7) begin
                        tx_state <= TX_STOP;
                        tx_out   <= 1'b1;       // stop bit
                    end else begin
                        bit_idx  <= bit_idx + 1'd1;
                        tx_out   <= tx_shift[0];
                        tx_shift <= {1'b0, tx_shift[7:1]};
                    end
                end else begin
                    baud_cnt <= baud_cnt + 1'd1;
                end
            end
            TX_STOP: begin
                if (baud_tick) begin
                    baud_cnt <= 8'd0;
                    tx_state <= TX_IDLE;
                    tx_out   <= 1'b1;
                end else begin
                    baud_cnt <= baud_cnt + 1'd1;
                end
            end
        endcase
    end
end

// =============================================================================
// Message Controller
// Sends "Hello from Tang Primer 20K!\r\n" every ~2 seconds
// =============================================================================

localparam MSG_LEN = 5'd29;

// Message ROM
function [7:0] msg_rom;
    input [4:0] idx;
    case (idx)
        5'd0:  msg_rom = "H";
        5'd1:  msg_rom = "e";
        5'd2:  msg_rom = "l";
        5'd3:  msg_rom = "l";
        5'd4:  msg_rom = "o";
        5'd5:  msg_rom = " ";
        5'd6:  msg_rom = "f";
        5'd7:  msg_rom = "r";
        5'd8:  msg_rom = "o";
        5'd9:  msg_rom = "m";
        5'd10: msg_rom = " ";
        5'd11: msg_rom = "T";
        5'd12: msg_rom = "a";
        5'd13: msg_rom = "n";
        5'd14: msg_rom = "g";
        5'd15: msg_rom = " ";
        5'd16: msg_rom = "P";
        5'd17: msg_rom = "r";
        5'd18: msg_rom = "i";
        5'd19: msg_rom = "m";
        5'd20: msg_rom = "e";
        5'd21: msg_rom = "r";
        5'd22: msg_rom = " ";
        5'd23: msg_rom = "2";
        5'd24: msg_rom = "0";
        5'd25: msg_rom = "K";
        5'd26: msg_rom = "!";
        5'd27: msg_rom = 8'h0D; // \r
        5'd28: msg_rom = 8'h0A; // \n
        default: msg_rom = 8'h00;
    endcase
endfunction

localparam MS_IDLE = 2'd0;
localparam MS_LOAD = 2'd1;
localparam MS_WAIT = 2'd2;

reg [1:0] ms_state;
reg [4:0] char_idx;
reg [25:0] delay_cnt;

localparam DELAY_TICKS = CLK_FREQ * 2; // 2 seconds

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        ms_state  <= MS_IDLE;
        char_idx  <= 5'd0;
        delay_cnt <= 26'd0;
        tx_start  <= 1'b0;
        tx_data   <= 8'd0;
    end else begin
        tx_start <= 1'b0; // default: pulse for one cycle

        case (ms_state)
            MS_IDLE: begin
                // Delay between messages
                if (delay_cnt == DELAY_TICKS - 1) begin
                    delay_cnt <= 26'd0;
                    char_idx  <= 5'd0;
                    ms_state  <= MS_LOAD;
                end else begin
                    delay_cnt <= delay_cnt + 1'd1;
                end
            end
            MS_LOAD: begin
                if (char_idx == MSG_LEN) begin
                    ms_state <= MS_IDLE;
                end else if (!tx_busy) begin
                    tx_data  <= msg_rom(char_idx);
                    tx_start <= 1'b1;
                    ms_state <= MS_WAIT;
                end
            end
            MS_WAIT: begin
                // Wait for TX to finish current byte
                if (!tx_busy) begin
                    char_idx <= char_idx + 1'd1;
                    ms_state <= MS_LOAD;
                end
            end
            default: ms_state <= MS_IDLE;
        endcase
    end
end

endmodule
