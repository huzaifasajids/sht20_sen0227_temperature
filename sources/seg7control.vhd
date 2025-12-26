library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity seg7control is
    generic (
        CLOCK_FREQUENCY : integer := 100_000_000
    );
    port (
		d3 : in std_logic_vector (3 downto 0);
        d2 : in std_logic_vector (3 downto 0);
        d1 : in std_logic_vector (3 downto 0);
        d0 : in std_logic_vector (3 downto 0);
        dpIn :  in std_logic_vector (3 downto 0);
        clk : in std_logic;
        rst : in std_logic; -- tie this to zero when not using reset
        seg : out std_logic_vector (6 downto 0);
        an : out std_logic_vector (3 downto 0);
        dp : out std_logic
	);
end seg7control;

architecture Behavioral of seg7control is

signal segClk : std_logic;

component clkDivider is
generic (
    DIVIDEBY : integer := 4
);
port (  
    clk_in   : in std_logic;
    clk_out  : out std_logic
);
end component;

component bcd2seg7
port ( 
    BCDin : in std_logic_vector (3 downto 0);
    Seven_Segment : out std_logic_vector (6 downto 0)
);
end component;

signal digit : std_logic_vector (3 downto 0);
signal count : unsigned (1 downto 0) := "00";

begin

	b2s7 : bcd2seg7
		port map(
		BCDin => digit,
		Seven_Segment => seg
	);

	cd1 : clkDivider
		generic map(CLOCK_FREQUENCY/1000)
		port map(
		clk_in => clk,
		clk_out => segClk
    );
		
	PROCESS
	BEGIN
		WAIT UNTIL RISING_EDGE(segClk);
		count <= count + 1;
	END PROCESS;

    PROCESS(clk)
    BEGIN
		if(clk'event and clk='1') then
            if (rst = '1') then
                an <= "1111"; dp <= '1';
            else
                CASE count is
                WHEN "00"   => digit <= d0; an <= "1110"; dp <= dpIn(0);
                WHEN "01"   => digit <= d1; an <= "1101"; dp <= dpIn(1);
                WHEN "10"   => digit <= d2; an <= "1011"; dp <= dpIn(2);
                WHEN OTHERS => digit <= d3; an <= "0111"; dp <= dpIn(3);
                END CASE;
            end if;
        end if;
    END PROCESS;

end Behavioral;