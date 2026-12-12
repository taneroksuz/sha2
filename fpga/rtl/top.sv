// Registers around the core for the FPGA measurements. The ports of the core
// are wider than the packages of the boards, so the inputs are shifted in and
// the result is shifted out serially. All paths of the core start and end at a
// register, which makes its timing measurable.
module top #(
    parameter integer VARIANT = 256
) (
    input  logic clk,
    input  logic rst,
    input  logic enable,
    input  logic shift,
    input  logic serial_in,
    output logic serial_out,
    output logic ready
);
  timeunit 1ns; timeprecision 1ps;

  localparam integer DATA_BITS = (VARIANT == 256) ? 512 : 1024;
  localparam integer INDEX_BITS = (VARIANT == 256) ? 64 : 128;

  logic rst_q;
  logic enable_q;
  logic shift_q;
  logic serial_q;
  logic ready_q;

  logic [DATA_BITS-1:0] data;
  logic [INDEX_BITS-1:0] index;
  logic [VARIANT-1:0] hash;
  logic [VARIANT-1:0] result;
  logic core_ready;

  sha2 #(
      .VARIANT(VARIANT)
  ) core (
      .rst(rst_q),
      .clk(clk),
      .Data(data),
      .Index(index),
      .Enable(enable_q),
      .Hash(hash),
      .Ready(core_ready)
  );

  always_ff @(posedge clk) begin
    rst_q    <= rst;
    enable_q <= enable;
    shift_q  <= shift;
    serial_q <= serial_in;
    ready_q  <= core_ready;

    if (shift_q) {index, data} <= {index[INDEX_BITS-2:0], data, serial_q};

    if (core_ready) result <= hash;
    else if (shift_q) result <= {result[VARIANT-2:0], 1'b0};
  end

  assign serial_out = result[VARIANT-1];
  assign ready = ready_q;

endmodule
