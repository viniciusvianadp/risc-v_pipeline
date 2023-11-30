library IEEE;
use IEEE.numeric_bit.all;
use IEEE.math_real.all;

entity if_stage is
    port(
        -- Inputs
        clock : in bit;
        reset : in bit;
        pcBranch : in bit_vector(63 downto 0);
        pcWrite : in bit;
        pcsrc : in bit;
        -- Outputs
        pcOut : out bit_vector(63 downto 0)
  );
end entity;


architecture if_arc of if_stage is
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
    component reg_falling_edge is
        generic(
            size : natural := 32
        );
        port (
          en, r, clk: in bit;
          i : in bit_vector (size-1 downto 0);
          o : out bit_vector (size-1 downto 0)
        );
    end component reg_falling_edge;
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

  signal PC_out : bit_vector(63 downto 0);
  signal pc_plus4 : bit_vector(63 downto 0);
  signal plus4 : bit_vector(63 downto 0);
  signal PC_in : bit_vector(63 downto 0);

  begin

    -------------------------------------------------------------------------
    -- STAGE 1: FETCH
    -------------------------------------------------------------------------

    -- Outputs
    pcOut <= PC_out;
    
    pc_src : mux2to1
    generic map(size => 64)
    port map(
      i0 => pc_plus4, 
      i1 => pcBranch, 
      o => PC_in, 
      sel => pcsrc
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

    programCounter : reg_falling_edge 
       generic map(size => 64)
       port map(
          r => reset, 
          clk => clock,
          en => pcWrite,
          i => PC_in, 
          o => PC_out
       );
end architecture;