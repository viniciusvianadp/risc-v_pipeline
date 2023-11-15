library IEEE;
use IEEE.numeric_bit.all;
use IEEE.math_real.all;

entity processor_df is
  port(
    -- Common
    clock : in bit;
    reset : in bit;
    -- From Control Unit
    pcsrc: in bit;
    memToReg: in bit;
    aluSrc: in bit;
    regWrite: in bit;
    -- To Control Unit
    opcode: out bit_vector(6 downto 0);
    zero:   out bit;
    -- From ALUControl
    aluCtrl: in bit_vector(3 downto 0);
    -- To ALUControl
    func7: out bit_vector(6 downto 0);
    func3: out bit_vector(2 downto 0);
    -- IM interface
    imAddr: out bit_vector(63 downto 0);
    imOut:  in bit_vector(31 downto 0);
    -- DM interface
    dmAddr: out bit_vector(63 downto 0);
    dmIn:   out bit_vector(63 downto 0);
    dmOut:  in bit_vector(63 downto 0)
  );
end entity processor_df;

architecture processor_df_arc of processor_df is
    component mux2to1 is
        generic(
            size : natural := 64
        );
        port(
            i0, i1: in bit_vector (size-1 downto 0);
            o : out bit_vector (size-1 downto 0);
            sel : in bit
        );
    end component mux2to1;
    component shiftleft1 is
        generic(
          ws: natural := 64); -- word size
        port(
          i: in  bit_vector(ws-1 downto 0); -- input
          o: out bit_vector(ws-1 downto 0)  -- output
        );
    end component shiftleft1;
    component signExtend is
        port(
            i: in  bit_vector(31 downto 0); -- input
            o: out bit_vector(63 downto 0) -- output
        );
    end component signExtend;
    component alu is
        generic (
          size : natural := 64
        );
        port (
          A, B : in  bit_vector(size-1 downto 0); -- inputs
          F    : out bit_vector(size-1 downto 0); -- output
          S    : in  bit_vector(3 downto 0); -- op selection
          Z    : out bit; -- zero flag
          Ov   : out bit; -- overflow flag
          Co   : out bit  -- carry out 
        );
    end component alu;
    component regfile is
        generic(
            reg_n:  natural := 10;
            word_s: natural := 64
        );
        port(
          clock:        in   bit;
          reset:        in   bit;
          regWrite:     in   bit;
          rr1, rr2, wr: in   bit_vector(natural(ceil(log2(real(reg_n))))-1 downto 0);
          d:            in   bit_vector(word_s-1 downto 0);
          q1, q2:       out  bit_vector(word_s-1 downto 0)
        );
    end component regfile;
    component PC is
        generic(
            size : natural := 32
        );
        port (
            r, clk: in bit;
            i : in bit_vector (size-1 downto 0);
            o : out bit_vector (size-1 downto 0)
        );
    end component PC;

    signal readData1, readData2, writeData, instruct_extended, aluB, ula_result : bit_vector(63 downto 0);
    signal PC_in, PC_out: bit_vector(63 downto 0);
    signal plus4, pc_plus4, shiftleft_result, pcBranch: bit_vector(63 downto 0);

    begin
        alu_src : mux2to1
          generic map(size => 64)
          port map(
            i0 => readData2,
            i1 => instruct_extended, 
            o => aluB, 
            sel => aluSrc
         );
   
       registerFile : regfile
          generic map(reg_n => 32, word_s => 64)
          port map(
            clock => clock, 
            reset => reset, 
            regWrite => regWrite, 
            rr1 => imOut(19 downto 15), 
            rr2 => imOut(24 downto 20), 
            wr => imOut(11 downto 7), 
            d => writeData, 
            q1 => readData1, 
            q2 => readData2
          );

       ula : alu
         port map(
            A => readData1, 
            B => aluB, 
            F => ula_result, 
            S => aluCtrl, 
            Z => zero, 
            Ov => open, 
            Co => open);

       signExtension_unit : signExtend
         port map(
            i => imOut, 
            o => instruct_extended
         );
   
       mem_To_Reg : mux2to1
         generic map(size => 64)
         port map(
            i0 => ula_result,
            i1 => dmOut, 
            o => writeData, 
            sel => memToReg   
         );

        programCounter : PC 
         generic map(size => 64)
         port map(
            r => reset, 
            clk => clock, 
            i => PC_in, 
            o => PC_out
         );

        -- constant 4 (PC = PC + 4)
        plus4 <= bit_vector(to_unsigned(4, 64));

        somador_PC_plus4 : alu
          port map(
            A => PC_out, 
            B => plus4, 
            F => pc_plus4, 
            S => "0010", -- add 
            Z => open,
            Ov => open,
            Co => open
         );

        somador_PCbranch : alu
          port map(
            A => PC_out, 
            B => shiftleft_result, 
            F => pcBranch, 
            S => "0010", -- add
            Z => open,
            Ov => open,
            Co => open
         );

        pc_src : mux2to1
          generic map(size => 64)
          port map(
            i0 => pc_plus4, 
            i1 => pcBranch, 
            o => PC_in, 
            sel => pcsrc
        );

        shift_left : shiftleft1
          generic map(ws => 64)
          port map(
            i => instruct_extended, 
            o => shiftleft_result
        );
        
        -- Outputs
        opcode <= imOut(6 downto 0);
        func7  <= imOut(31 downto 25);
        func3  <= imOut(14 downto 12);
        dmAddr <= ula_result;
        dmIn   <= readData2;
        imAddr <= PC_out;
end architecture processor_df_arc;