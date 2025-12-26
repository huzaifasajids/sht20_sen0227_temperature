library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity clkDivider is
generic(DIVIDEBY : integer := 4);
port (  
        clk_in   : in std_logic;
        clk_out  : out std_logic
);
end clkDivider;

architecture Behavioral of clkDivider is
  
signal count: integer:=1;
signal tmp : std_logic := '0';
  
begin
  
	process(clk_in)
	begin
		if(clk_in'event and clk_in='1') then
			count <= count+1;
			if (count = DIVIDEBY/2) then
				tmp <= NOT tmp;
				count <= 1;
			end if;
		end if;
		clk_out <= tmp;
	end process;

end Behavioral;