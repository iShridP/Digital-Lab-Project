library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity RLE_decoder is
port
	(
		clk : in std_logic;
		reset : in std_logic;
		data_in : in std_logic_vector(15 downto 0);
		start : in std_logic;
		reduced_length : in unsigned(7 downto 0);
		data_out : out std_logic_vector(7 downto 0);
		done : out std_logic
	);
end entity;

architecture rtl of RLE_decoder is

--Matrix storage
type mem_t is array (0 to 63) of std_logic_vector(7 downto 0);
signal mem : mem_t;

--RLE buffer
type rle_t is array (0 to 63) of std_logic_vector(15 downto 0);
signal rle_buffer : rle_t;

--Zigzag LUT (same as encoder)
type zigzag_t is array (0 to 63) of integer range 0 to 63;
constant zigzag_order : zigzag_t :=
	(
		0, 1, 8,
		16, 9, 2,
		3, 10, 17, 24,
		32, 25, 18, 11, 4,
		5, 12, 19, 26, 33, 40,
		48, 41, 34, 27, 20, 13, 6,
		7, 14, 21, 28, 35, 42, 49, 56,
		57, 50, 43, 36, 29, 22, 15,
		23, 30, 37, 44, 51, 58,
		59, 52, 45, 38, 31,
		39, 46, 53, 60,
		61, 54, 47,
		55, 62,
		63
	);

--FSM definition
type state_t is (LOAD_MEM, DECODE, OUTPUT);
signal curr_state, next_state: state_t := LOAD_MEM;

--Signals
signal done_buff: std_logic := '0';
signal r_index, m_index, c_index: integer range 0 to 63 := 0;

begin
done <= done_buff;

--FSM logic
process(clk,reset)
begin
if reset = '1' then
	curr_state <= LOAD_MEM;
	next_state <= LOAD_MEM;
	r_index <= 0;
	m_index <= 0;
	c_index <= 0;
	done_buff <= '0';
elsif rising_edge(clk) then
	curr_state <= next_state;
	
	case next_state is
		--Load data_in into rle_buffer array
		when LOAD_MEM =>
			if start = '1' then
				rle_buffer(r_index) <= data_in;
				if r_index = to_integer(reduced_length) - 1 then 
					next_state <= DECODE;
					r_index <= 0; 
				else
					r_index <= r_index + 1;
					next_state <= LOAD_MEM;
				end if;
			end if;
			
		--Decode using the zigzag order
		when DECODE =>
			if c_index < to_integer(unsigned(rle_buffer(r_index)(15 downto 8))) then
				mem(zigzag_order(m_index)) <= rle_buffer(r_index)(7 downto 0);
				c_index <= c_index + 1;
				m_index <= (m_index + 1) mod 64;
				next_state <= DECODE;
			elsif r_index < to_integer(reduced_length) - 1 then
				r_index <= r_index + 1;
				c_index <= 0;
				next_state <= DECODE;
			else
				next_state <= OUTPUT;
				m_index <= 0;
			end if;
		
		--Output mem array
		when OUTPUT =>
			done_buff <= '1';
			data_out <= mem(m_index);
			if m_index = 63 then
				next_state <= LOAD_MEM;
			else
				m_index <= m_index + 1;
				next_state <= OUTPUT;
			end if;
	end case;
end if;
end process;

end architecture;