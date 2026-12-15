`default_nettype none
`timescale 1ns / 1ps

/* This testbench just instantiates the module and makes some convenient wires
   that can be driven / tested by the cocotb test.py.
*/
module tb ();

// Dump the signals to a FST file. You can view it with gtkwave or surfer.
initial begin
  $dumpfile("tb.fst");
  $dumpvars(0, tb);
  #1;
end

// Wire up the inputs and outputs:
reg clk;
reg rst_n;
reg ena;
reg [7:0] ui_in;
reg [7:0] uio_in;
wire [7:0] uo_out;
wire [7:0] uio_out;
wire [7:0] uio_oe;

// Replace tt_um_example with your module name:
tt_um_RISCY cpu_inst (
  .ui_in  (ui_in),    // Dedicated inputs
  .uo_out (uo_out),   // Dedicated outputs
  .uio_in (uio_in),   // IOs: Input path
  .uio_out(uio_out),  // IOs: Output path
  .uio_oe (uio_oe),   // IOs: Enable path (active high: 0=input, 1=output)
  .ena    (ena),      // enable - goes high when design is selected
  .clk    (clk),      // clock
  .rst_n  (rst_n)     // not reset
);

// SPI Flash and PSRAM tests

wire spi_flash_clk;
wire spi_psram_clk;
assign spi_flash_clk = uio_out[3];
assign spi_psram_clk = uio_out[3];

wire spi_ce0 = uio_out[0];
wire spi_ce1 = uio_out[6];
wire spi_ce2 = uio_out[7];

wire spi_io3 = uio_oe[5] ? uio_out[5] : 'z;
wire spi_io2 = uio_oe[4] ? uio_out[4] : 'z;
wire spi_io1 = uio_oe[2] ? uio_out[2] : 'z;
wire spi_io0 = uio_oe[1] ? uio_out[1] : 'z;
assign uio_in = {uio_out[7:6], spi_io3, spi_io2, uio_out[3], spi_io1, spi_io0, uio_out[0]};

spiflash #(.FILENAME("firmware/firmware.hex")) spiflash (
  .csb(spi_ce0),
  .clk(spi_flash_clk),
  .io0(spi_io0),
  .io1(spi_io1),
  .io2(spi_io2),
  .io3(spi_io3)
);

psram psram_I (
  .ce_n(spi_ce1),
  .sck (spi_psram_clk),
  .dio ({spi_io3, spi_io2, spi_io1, spi_io0})
);

psram psram_I2 (
  .ce_n(spi_ce2),
  .sck (spi_psram_clk),
  .dio ({spi_io3, spi_io2, spi_io1, spi_io0})
);

endmodule
