library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity bin2bcd is
    Port ( binary : in STD_LOGIC_VECTOR (11 downto 0);
           thousands : out STD_LOGIC_VECTOR (3 downto 0);
           hundreds : out STD_LOGIC_VECTOR (3 downto 0);
           tens : out STD_LOGIC_VECTOR (3 downto 0);
           unit : out STD_LOGIC_VECTOR (3 downto 0));
end bin2bcd;

architecture Behavioral of bin2bcd is

begin
    process(binary)
        variable i : integer := 0;
        variable bcd : std_logic_vector(28 downto 0);
    
    begin
        bcd := (others => '0');
        bcd(11 downto 0) := binary;
        
        for i in 0 to 12 loop
            bcd(28 downto 0) := bcd(27 downto 0) & '0';
            
            if(i<12 and bcd(16 downto 13)> "0100") then
                bcd(16 downto 13) := bcd(16 downto 13) + "0011";
            end if;
            
            if(i<12 and bcd(20 downto 17) > "0100") then
                bcd(20 downto 17) := bcd(20 downto 17) + "0011";
            end if;
            
            if(i<12 and bcd(24 downto 21) > "0100") then
                bcd(24 downto 21) := bcd(24 downto 21) + "0011";
            end if;
            
            if(i<12 and bcd(28 downto 25) > "0100") then
                bcd(28 downto 25) := bcd(28 downto 25) + "0011";
            end if;
        end loop;
        
        thousands <= bcd(28 downto 25);
        hundreds <= bcd(24 downto 21);
        tens <= bcd(20 downto 17);
        unit <= bcd(16 downto 13);
    end process;

end Behavioral;