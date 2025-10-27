library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
 
entity RLE_encoder is
	port(
		clk: in std_logic;
		reset: in std_logic;
		start: in std_logic;
		data_in: in std_logic_vector(7 downto 0);
		data_out: out std_logic_vector(15 downto 0);
		done: out std_logic;
		reduced_length: out unsigned(7 downto 0)
	);	
end entity;

architecture arch of RLE_encoder is

--Matrix storage
type mem_t is array (0 to 63) of std_logic_vector(7 downto 0);
signal mem : mem_t;

--Zigzag order of 8x8 matrix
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

--RLE buffer
type rle_t is array (0 to 63) of std_logic_vector(15 downto 0);
signal rle_buffer : rle_t;

--FSM definition
type state_t is (LOAD_MEM, ENCODE, OUTPUT);
signal curr_state, next_state: state_t := LOAD_MEM;

--Signals	
signal m_index, z_index, r_index, b_index: integer range 0 to 63 := 0;
signal done_buff: std_logic := '0';
signal reduced_length_buff: unsigned(7 downto 0) := (others => '0');

begin
done <= done_buff;
reduced_length <= reduced_length_buff;

--FSM logic
process(clk, reset)
begin
if reset = '1' then
	curr_state <= LOAD_MEM;
	next_state <= LOAD_MEM;
	m_index <= 0;
	z_index <= 0;
	r_index <= 0;
	b_index <= 0;
	done_buff <= '0';
	reduced_length_buff <= (others=>'0');
elsif rising_edge(clk) then
	curr_state <= next_state;

	case next_state is
		--Load data_in into mem array
		when LOAD_MEM =>
			if start = '1' then
				mem(m_index) <= data_in;
				if m_index = 63 then				
					next_state <= ENCODE;
					z_index <= 0;
					r_index <= 0;
				else
					m_index <= m_index + 1;
					next_state <= LOAD_MEM;
				end if;
			end if;

		--Encode in the zigzag order
		when ENCODE =>
			if z_index = 0 then
				rle_buffer(0) <= "00000001" & mem(zigzag_order(z_index)); 
				r_index <= 0;
			else
				if rle_buffer(r_index)(7 downto 0) = mem(zigzag_order(z_index)) then
					-- increment count
					rle_buffer(r_index) <= std_logic_vector(unsigned(rle_buffer(r_index)(15 downto 8)) + 1) & mem(zigzag_order(z_index));
				else
					rle_buffer(r_index + 1) <= "00000001" & mem(zigzag_order(z_index));
					r_index <= r_index + 1;
				end if;
			end if;

			if z_index = 63 then
				reduced_length_buff <= to_unsigned(r_index + 1, 8);
				next_state <= OUTPUT;
				b_index <= 0;
			else
				z_index <= z_index + 1;
				next_state <= ENCODE;
			end if;

		--Output RLE buffer
		when OUTPUT =>
			done_buff <= '1';
			data_out <= rle_buffer(b_index);
			if b_index = to_integer(reduced_length_buff) - 1 then
				next_state <= LOAD_MEM;
			else
				b_index <= b_index + 1;
				next_state <= OUTPUT;
			end if;
	end case;
end if;
end process;
end architecture;
