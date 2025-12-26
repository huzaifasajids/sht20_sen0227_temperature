library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity sht20_top is
Port (
    clk         :   in std_logic;
    rst         :   in std_logic;
    sda         :   inout std_logic;
    scl         :   out std_logic;
    seg         :   out std_logic_vector (6 downto 0);
    an          :   out std_logic_vector (3 downto 0);
    dp          :   out std_logic
);
end sht20_top;

architecture Behavioral of sht20_top is

-- Component Declaration

component clkDivider is
generic (
    DIVIDEBY : integer := 4
);
port (  
    clk_in   : in std_logic;
    clk_out  : out std_logic
);
end component;

component i2c_master_sht20 is
    Port (
        clk_200kHz  : in  std_logic;
        sda        : inout std_logic;
        scl        : out std_logic;
        rst         : in std_logic;
        temp_data  : out std_logic_vector(11 downto 0)
    );
end component;

component bin2bcd is
    Port ( 
		binary : in STD_LOGIC_VECTOR (11 downto 0);
		thousands : out STD_LOGIC_VECTOR (3 downto 0);
		hundreds : out STD_LOGIC_VECTOR (3 downto 0);
		tens : out STD_LOGIC_VECTOR (3 downto 0);
		unit : out STD_LOGIC_VECTOR (3 downto 0)
	);
end component;

component seg7control
    Port (
		d3 : in std_logic_vector (3 downto 0);
        d2 : in std_logic_vector (3 downto 0);
        d1 : in std_logic_vector (3 downto 0);
        d0 : in std_logic_vector (3 downto 0);
        dpIn :  in std_logic_vector (3 downto 0);
        clk : in std_logic;								-- clock input (should be around 1~4msec)
        rst : in std_logic; -- tie this to zero when not using reset
        seg : out std_logic_vector (6 downto 0);
        an : out std_logic_vector (3 downto 0);
        dp : out std_logic
	);
end component;

signal clk_200KHz   :   std_logic;
signal temp_data    :   std_logic_vector(11 downto 0);
signal d3, d2, d1, d0    :   std_logic_vector(3 downto 0);

signal rstcount: integer:=1;
signal i2crst : std_logic := '0';

begin

cd_inst : clkDivider
    generic map(500)
    port map(
    clk_in => clk,
    clk_out => clk_200KHz
);
  
    process(clk_200KHz)
    begin
        if(clk_200KHz'event and clk_200KHz='1') then
            if (rstcount = 200000) then
                rstcount <= 1;
                i2crst <= '1';
            else
                rstcount <= rstcount+1;
                i2crst <= '0';
            end if;
        end if;
    end process;

i2c_master_sht20_inst : i2c_master_sht20
    port map(
    clk_200kHz => clk_200KHz,
    sda => sda,
    scl => scl,
    rst => i2crst,
    temp_data => temp_data
);

uut: bin2bcd PORT MAP (
    binary => temp_data,
    thousands => d3,
    hundreds => d2,
    tens => d1,
    unit => d0
);
	
s7c : seg7control
    port map (
    d3 => d3,
    d2 => d2,
    d1 => d1,
    d0 => d0,
    dpIn => "1011",
    clk => clk,
    rst => rst,
    seg => seg,
    an => an,
    dp => dp
);

end Behavioral;
