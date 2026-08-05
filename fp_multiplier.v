`timescale 1ns / 1ps
module multiplieralu (
    input  [31:0] a,
    input  [31:0] b,
    output reg [31:0] result
);

reg        sign_res;

reg [7:0]  exp_a, exp_b;
reg [22:0] frac_a, frac_b;

reg [23:0] mant_a, mant_b;
reg [47:0] mant_product;

reg [8:0]  exp_res;

reg [22:0] final_frac;

reg guard_bit;
reg round_bit;
reg sticky_bit;

reg [24:0] rounded_mantissa;

always @(*) begin

    sign_res = a[31] ^ b[31];

    exp_a  = a[30:23];
    exp_b  = b[30:23];

    frac_a = a[22:0];
    frac_b = b[22:0];

    result = 32'b0;

    //--------------------------------------------------
    // NaN Handling
    //--------------------------------------------------

    if ((exp_a == 8'hFF && frac_a != 0) ||
        (exp_b == 8'hFF && frac_b != 0))
    begin
        result = 32'h7FC00000; // Quiet NaN
    end

    //--------------------------------------------------
    // Infinity × Zero = NaN
    //--------------------------------------------------

    else if (((exp_a == 8'hFF && frac_a == 0) &&
              (exp_b == 8'h00 && frac_b == 0)) ||

             ((exp_b == 8'hFF && frac_b == 0) &&
              (exp_a == 8'h00 && frac_a == 0)))
    begin
        result = 32'h7FC00000;
    end

    //--------------------------------------------------
    // Infinity Handling
    //--------------------------------------------------

    else if (exp_a == 8'hFF && frac_a == 0)
    begin
        result = {sign_res,8'hFF,23'b0};
    end

    else if (exp_b == 8'hFF && frac_b == 0)
    begin
        result = {sign_res,8'hFF,23'b0};
    end

    //--------------------------------------------------
    // Zero Handling
    //--------------------------------------------------

    else if ((exp_a == 0 && frac_a == 0) ||
             (exp_b == 0 && frac_b == 0))
    begin
        result = {sign_res,31'b0};
    end

    //--------------------------------------------------
    // Normal/Subnormal Multiply
    //--------------------------------------------------

    else begin

        // Hidden bit handling

        mant_a = (exp_a == 0) ?
                 {1'b0, frac_a} :
                 {1'b1, frac_a};

        mant_b = (exp_b == 0) ?
                 {1'b0, frac_b} :
                 {1'b1, frac_b};

        // Effective exponent

        exp_res =
            ((exp_a == 0) ? 9'd1 : {1'b0,exp_a}) +
            ((exp_b == 0) ? 9'd1 : {1'b0,exp_b}) -
            9'd127;

        // Multiply mantissas

        mant_product = mant_a * mant_b;

        // Normalize

        if (mant_product[47]) begin
            mant_product = mant_product >> 1;
            exp_res      = exp_res + 1;
        end

        // Extract fraction

        final_frac = mant_product[45:23];

        // GRS bits

        guard_bit  = mant_product[22];
        round_bit  = mant_product[21];
        sticky_bit = |mant_product[20:0];

        // Round-to-nearest-even

        rounded_mantissa = {2'b01, final_frac};

        if (guard_bit &&
            (round_bit ||
             sticky_bit ||
             final_frac[0]))
        begin
            rounded_mantissa =
                rounded_mantissa + 1'b1;
        end

        // Renormalize after rounding

        if (rounded_mantissa[24]) begin
            rounded_mantissa =
                rounded_mantissa >> 1;

            exp_res = exp_res + 1;
        end

        // Overflow

        if (exp_res >= 255) begin
            result = {
                sign_res,
                8'hFF,
                23'b0
            };
        end

        // Underflow
        // (simplified: flush to zero)

        else if (exp_res <= 0) begin
            result = {
                sign_res,
                31'b0
            };
        end

        // Normal result

        else begin
            result = {
                sign_res,
                exp_res[7:0],
                rounded_mantissa[22:0]
            };
        end

    end

end

endmodule
