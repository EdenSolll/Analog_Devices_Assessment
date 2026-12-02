library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity cdc_word_sync is
  generic (
    WIDTH : INTEGER := 24
          );
  port (
    -- source domain
    src_clk   : in std_logic;
    src_rst   : in std_logic;
    src_valid : in std_logic;
    src_data  : in std_logic_vector(WIDTH - 1 downto 0);
    src_ready : out std_logic;
    -- destination domain
    dst_clk   : in std_logic;
    dst_rst   : in std_logic;
    dst_valid : out std_logic;
    dst_data  : out std_logic_vector(WIDTH - 1 downto 0)
  );
end cdc_word_sync;

architecture structural of cdc_word_sync is

  -- FSM type and signal
  type t_src_state is (RECEIVE_READY, WAIT_LOOPBACK);
  signal src_state : t_src_state;

  -- tx (src) signals
  signal tx_en : std_logic;
  signal src_edge_en : std_logic;
  signal src_data_reg : std_logic_vector(WIDTH - 1 downto 0) := (others => '0');
  signal src_sig_ready : std_logic; -- internal signal for src_ready so signal can be ready from

  -- loopback (dst) signals
  signal loopback_edge_en : std_logic;
  signal dst_valid_reg : std_logic := '0';
  signal dst_data_reg : std_logic_vector(WIDTH - 1 downto 0) := (others => '0');

  -- dual edge detection & synchronization component
  component dual_edge_sync is
    port (
      send_clk    : in std_logic;
      receive_clk : in std_logic;
      send_rst    : in std_logic;
      receive_rst : in std_logic;
      en          : in std_logic;
      edge_en     : out std_logic
    );
  end component;

begin

  -- src FSM
  process(src_clk)
  begin
    if src_clk'event and src_clk = '1' then
      if src_rst = '1' then
        src_state <= RECEIVE_READY;
      else
        case src_state is
          when RECEIVE_READY =>
            if src_valid = '1' and src_sig_ready = '1' then
              src_state <= WAIT_LOOPBACK;
            else
              src_state <= RECEIVE_READY;
            end if;
          when WAIT_LOOPBACK =>
            if loopback_edge_en = '1' then
              src_state <= RECEIVE_READY;
            else
              src_state <= WAIT_LOOPBACK;
            end if;
        end case;
      end if;
    end if;
  end process;

  -- src FSM control signals
  -- src_ready control signal logic
  process(src_clk)
  begin
    if src_clk'event and src_clk = '1' then
      if src_rst = '1' then
        src_sig_ready <= '1';
      elsif src_state = RECEIVE_READY then
        src_sig_ready <= '1';
      else
        src_sig_ready <= '0';
      end if;
    end if;
  end process;

  -- src_ready output signal assignment
  src_ready <= src_sig_ready;

  -- tx_en control signal logic;
  process(src_clk)
  begin
    if src_clk'event and src_clk = '1' then
      if src_rst = '1' then
        tx_en <= '0';
      elsif src_state = RECEIVE_READY then
        tx_en <= '0';
      else
        tx_en <= '1';
      end if;
    end if;
  end process;

  -- src data register
  process(src_clk)
  begin
    if src_clk'event and src_clk = '1' then
      if src_rst = '1' then
        src_data_reg <= (others => '0');
      elsif src_valid = '1' and src_sig_ready = '1' then
        src_data_reg <= src_data;
      end if;
    end if;
  end process;

  -- tx dual edge detection enable circuit instantiation
  tx_dual_edge : dual_edge_sync
   port map(
      send_clk => src_clk,
      receive_clk => dst_clk,
      send_rst => src_rst,
      receive_rst => dst_rst,
      en => tx_en,
      edge_en => src_edge_en
  );

  -- destination valid register
  process(dst_clk)
  begin
    if dst_clk'event and dst_clk = '1' then
      if dst_rst = '1' then
        dst_valid_reg <= '0';
      else
        dst_valid_reg <= src_edge_en;
      end if;
    end if;
  end process;

  -- destination valid output signal assignment
  dst_valid <= dst_valid_reg;

  -- loopback dual edge detection enable circuit instantiation
  loopback_dual_edge : dual_edge_sync
   port map(
      send_clk => dst_clk,
      receive_clk => src_clk,
      send_rst => dst_rst,
      receive_rst => src_rst,
      en => src_edge_en,
      edge_en => loopback_edge_en
  );

  -- dst data register
  process(dst_clk)
  begin
    if dst_clk'event and dst_clk = '1' then
      if dst_rst = '1' then
        dst_data_reg <= (others => '0');
      elsif src_edge_en then
        dst_data_reg <= src_data_reg;
      end if;
    end if;
  end process;

  -- data output
  dst_data <= dst_data_reg;

end structural;
