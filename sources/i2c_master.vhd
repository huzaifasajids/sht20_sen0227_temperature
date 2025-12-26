library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity i2c_master_sht20 is
    Port (
        clk_200kHz  : in  std_logic;
        sda        : inout std_logic;
        scl        : out std_logic;
        rst         : in std_logic;
        temp_data  : out std_logic_vector(11 downto 0)
    );
end i2c_master_sht20;

architecture rtl of i2c_master_sht20 is

    -- SHT20 I2C 7-bit address is 0x40
    constant sensor_address_write : std_logic_vector(7 downto 0) := "10000000"; -- 0x80
    constant sensor_temp_cmd  : std_logic_vector(7 downto 0) := "11110011"; -- 0xF3
    constant sensor_address_read  : std_logic_vector(7 downto 0) := "10000001"; -- 0x81

    type state_type is (
        POWER_UP, START, SEND_WRITE, SEND_WRITE_ACK, SEND_TEMP_CMD, SEND_TEMP_CMD_ACK, WAIT_TEMP_MEAS,
        START2, SEND_READ, SEND_READ_ACK, RECV_TMSB, RECV_TMSB_ACK, RECV_TLSB, RECV_TLSB_NACK, STOP
    );

    signal state     : state_type := POWER_UP;
    signal counter   : integer := 1;
    signal clk_count : integer := 1;
    signal clk_reg   : std_logic := '1';
    signal o_bit     : std_logic := '1';
    signal tMSB      : std_logic_vector(7 downto 0) := (others => '0');
    signal tLSB      : std_logic_vector(7 downto 0) := (others => '0');
    signal bit_count : integer := 7;
    signal temp_reg  : std_logic_vector(13 downto 0) := (others => '0');

    signal sda_dir   : std_logic;
    signal i_bit     : std_logic;
    signal ack       : std_logic;
    
    signal temp_raw    : integer := 0;
    signal temp_centi  : integer := 0; -- temperature in °C x 100


begin

    scl <= clk_reg;

    process(clk_200kHz)
    begin
        if rising_edge(clk_200kHz) then
            if (rst = '1') then
                clk_count <= 1;
                clk_reg <= '1';
                state <= POWER_UP;
                counter <= 1;
                o_bit <= '1';
                tMSB <= (others => '0');
                tLSB <= (others => '0');
                bit_count <= 7;
            else 
                -- Generate SCL from clk_200kHz
                if clk_count = 10 then       -- to generate a 10KHz clock
                    clk_count <= 1;
                    clk_reg <= not clk_reg; -- 1 to 10 clk low, 11 to 20 high
                else
                    clk_count <= clk_count + 1;
                end if;
    
                -- FSM main logic
                counter <= counter + 1;
    
                case state is
                    when POWER_UP =>
                        if counter = 20000 then
                            counter <= 1;
                            state <= START;
                        end if;
    
                    when START =>
                        if counter = 5 then
                            o_bit <= '0'; -- START condition
                        elsif counter = 15 then
                            counter <= 1;
                            bit_count <= 7;
                            state <= SEND_WRITE;
                        end if;
    
                    when SEND_WRITE =>
                        o_bit <= sensor_address_write(bit_count);
                        if counter = 20 then
                            counter <= 1;
                            if (bit_count = 0) then
                                state <= SEND_WRITE_ACK;
                            else
                                bit_count <= bit_count - 1;
                            end if;
                        end if;
    
                    when SEND_WRITE_ACK =>
                        if counter = 20 then
                            counter <= 1;
                            state <= SEND_TEMP_CMD;
                            bit_count <= 7;
                        end if;
    
                    when SEND_TEMP_CMD =>
                        o_bit <= sensor_temp_cmd(bit_count);
                        if counter = 20 then
                            counter <= 1;
                            if (bit_count = 0) then
                                state <= SEND_TEMP_CMD_ACK;
                            else
                                bit_count <= bit_count - 1;
                            end if;
                        end if;
    
                    when SEND_TEMP_CMD_ACK =>
                        if counter = 20 then
                            counter <= 1;
                            state <= WAIT_TEMP_MEAS;
                            bit_count <= 7;
                        end if;
    
                    when WAIT_TEMP_MEAS =>
                        o_bit <= '1';
                        if counter = 20005 then
                            counter <= 1;
                            state <= START2;
                        end if;
    
                    when START2 =>
                        if counter = 5 then
                            o_bit <= '0'; -- START condition
                        elsif counter = 15 then
                            counter <= 1;
                            bit_count <= 7;
                            state <= SEND_READ;
                        end if;
    
                    when SEND_READ =>
                        o_bit <= sensor_address_read(bit_count);
                        if counter = 20 then
                            counter <= 1;
                            if (bit_count = 0) then
                                state <= SEND_READ_ACK;
                            else
                                bit_count <= bit_count - 1;
                            end if;
                        end if;
    
                    when SEND_READ_ACK =>
                        if counter = 9 then
                            ack <= i_bit;
                        end if;
                        if counter = 10 and ack = '0' then
                            counter <= 1;
                            bit_count <= 7;
                            state <= RECV_TMSB;
                        end if;
                        if counter = 20 then
                            counter <= 1;
                            state <= WAIT_TEMP_MEAS;
                        end if;
    
                    when RECV_TMSB =>
                        tMSB(bit_count) <= i_bit;
                        if counter = 20 then
                            counter <= 1;
                            if (bit_count = 0) then
                                state <= RECV_TMSB_ACK;
                            else
                                bit_count <= bit_count - 1;
                            end if;
                        end if;
    
                    when RECV_TMSB_ACK =>
                        o_bit <= '1';
                        if counter = 20 then
                            counter <= 1;
                            state <= RECV_TLSB;
                        end if;
    
                    when RECV_TLSB =>
                        tLSB(bit_count) <= i_bit;
                        if counter = 20 then
                            counter <= 1;
                            if (bit_count = 0) then
                                state <= RECV_TLSB_NACK;
                            else
                                bit_count <= bit_count - 1;
                            end if;
                        end if;
    
                    when RECV_TLSB_NACK =>
                        o_bit <= '1';   -- nack?
                        if counter = 30 then
                            counter <= 1;
                            state <= POWER_UP;
                        end if;
    
                    when others =>
                        state <= POWER_UP;
                end case;
            end if;
        end if;
    end process;

    -- SDA direction control
    process(state)
    begin
        if (state = POWER_UP or state = START or state = SEND_WRITE or state = SEND_TEMP_CMD or 
            state = WAIT_TEMP_MEAS or state = START2 or state = SEND_READ or state = RECV_TMSB_ACK or 
            state = RECV_TLSB_NACK) then
            sda_dir <= '1';
        else
            sda_dir <= '0';
        end if;
    end process;

    -- Drive SDA
    sda <= o_bit when sda_dir = '1' else 'Z';

    -- Sample SDA
    i_bit <= sda;

    -- Output temperature data
    process(clk_200kHz)
    begin
        if rising_edge(clk_200kHz) then
            if state = RECV_TLSB_NACK then
                temp_reg <= tMSB & tLSB(7 downto 2);
            end if;
        end if;
    end process;
    
    process(clk_200kHz)
    begin
        if rising_edge(clk_200kHz) then
            temp_raw <= to_integer(unsigned(temp_reg));
            temp_centi <= ((17572 * temp_raw) / 65536) - 4685;
            temp_data <= std_logic_vector(to_unsigned(temp_centi, temp_data'length));
        end if;
    end process;

end rtl;
