`timescale 1ns / 1ps

module fp_alu (
    input  [31:0] a,
    input  [31:0] b,
    input  [1:0]  alu_sel,
    output reg [31:0] result
);

wire [31:0] add_result;
wire [31:0] sub_result;
wire [31:0] mul_result;
wire [31:0] div_result;

wire [31:0] b_sub;

// For subtraction: A - B = A + (-B)
assign b_sub = {~b[31], b[30:0]};


//------------------------------
// Adder
//------------------------------
fp_adder_subtractor ADDER (
    .a(a),
    .b(b),
    .result(add_result)
);


//------------------------------
// Subtractor
//------------------------------
fp_adder_subtractor SUBTRACTOR (
    .a(a),
    .b(b_sub),
    .result(sub_result)
);


//------------------------------
// Multiplier
//------------------------------
multiplieralu MULTIPLIER (
    .a(a),
    .b(b),
    .result(mul_result)
);


//------------------------------
// Divider
//------------------------------
fp_divider DIVIDER (
    .a(a),
    .b(b),
    .result(div_result)
);


//------------------------------
// ALU Operation Select
//------------------------------
always @(*) begin
    case (alu_sel)

        2'b00 : result = add_result; // A + B

        2'b01 : result = sub_result; // A - B

        2'b10 : result = mul_result; // A * B

        2'b11 : result = div_result; // A / B

        default : result = 32'b0;

    endcase
end

endmodule
