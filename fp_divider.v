`timescale 1ns/1ps
module fp_divider (
    input  [31:0] a,
    input  [31:0] b,
    output reg [31:0] result
);

reg sign_a, sign_b, sign_r;
reg [7:0] exp_a, exp_b;
reg [7:0] exp_r;

reg [23:0] mant_a, mant_b;
reg [47:0] mant_div;

integer shift;

always @(*) begin

    sign_a = a[31];
    sign_b = b[31];

    exp_a  = a[30:23];
    exp_b  = b[30:23];

    mant_a = (exp_a == 0) ? {1'b0,a[22:0]} :
                             {1'b1,a[22:0]};

    mant_b = (exp_b == 0) ? {1'b0,b[22:0]} :
                             {1'b1,b[22:0]};

    result = 32'd0;

    //----------------------------------
    // NaN Handling
    //----------------------------------
    if ((exp_a == 8'hFF && a[22:0] != 0) ||
        (exp_b == 8'hFF && b[22:0] != 0))
    begin
        result = 32'h7FC00000;
    end

    //----------------------------------
    // Infinity Cases
    //----------------------------------
    else if ((exp_a == 8'hFF && a[22:0]==0) &&
             (exp_b == 8'hFF && b[22:0]==0))
    begin
        result = 32'h7FC00000;
    end

    else if (exp_a == 8'hFF && a[22:0]==0)
    begin
        result = {(sign_a^sign_b),8'hFF,23'd0};
    end

    else if (exp_b == 8'hFF && b[22:0]==0)
    begin
        result = {(sign_a^sign_b),31'd0};
    end

    //----------------------------------
    // Divide by Zero
    //----------------------------------
    else if ((exp_b==0) && (b[22:0]==0))
    begin
        result = {(sign_a^sign_b),8'hFF,23'd0};
    end

    //----------------------------------
    // Zero Dividend
    //----------------------------------
    else if ((exp_a==0) && (a[22:0]==0))
    begin
        result = {(sign_a^sign_b),31'd0};
    end

    //----------------------------------
    // Normal Division
    //----------------------------------
    else begin

        //----------------------------------
        // Sign
        //----------------------------------
        sign_r = sign_a ^ sign_b;

        //----------------------------------
        // Exponent
        //----------------------------------
        exp_r = exp_a - exp_b + 8'd127;

        //----------------------------------
        // Mantissa Division
        //----------------------------------
        mant_div = ({24'd0,mant_a} << 23) / mant_b;

        //----------------------------------
        // Normalize
        //----------------------------------
        if (mant_div[23]) begin
            // already normalized
        end
        else begin
            shift = 0;

            while ((mant_div[23] == 0) &&
                   (exp_r > 0) &&
                   (shift < 24))
            begin
                mant_div = mant_div << 1;
                exp_r = exp_r - 1;
                shift = shift + 1;
            end
        end

        //----------------------------------
        // Overflow
        //----------------------------------
        if (exp_r >= 8'hFF) begin
            result = {sign_r,8'hFF,23'd0};
        end

        //----------------------------------
        // Underflow
        //----------------------------------
        else if (exp_r <= 0) begin
            result = {sign_r,31'd0};
        end

        //----------------------------------
        // Pack Result
        //----------------------------------
        else begin
            result = {
                        sign_r,
                        exp_r,
                        mant_div[22:0]
                     };
        end
    end

end

endmodule
