library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity dual_edge_sync is
  port (
    send_clk    : in std_logic;
    receive_clk : in std_logic;
    send_rst    : in std_logic;
    receive_rst : in std_logic;
    en          : in std_logic;
    edge_en     : out std_logic
  );
end dual_edge_sync;

architecture RTL of dual_edge_sync is
  -- sending subsystem signals
  signal send_sys_in, send_sys_out : std_logic;
  -- receiving subsystem signals
  signal two_ff_sync  : std_logic_vector(1 downto 0);
  signal dual_edge_ff : std_logic;
begin

  -- sending subsystem
  with en select
    send_sys_in <= send_sys_out when '0',
                    not send_sys_out when others;

  process(send_clk)
  begin
    if send_clk'event and send_clk = '1' then
      if send_rst = '1' then
        send_sys_out <= '0';
      else
        send_sys_out <= send_sys_in;
      end if;
    end if;
  end process;

  -- receiving subsystem
  -- 2 FF synchronizer
  process(receive_clk)
  begin
    if receive_clk'event and receive_clk = '1' then
      if receive_rst = '1' then
        two_ff_sync <= "00";
      else
        two_ff_sync(0) <= send_sys_out;
        two_ff_sync(1) <= two_ff_sync(0);
      end if;
    end if;
  end process;

  -- dual edge detector
  process(receive_clk)
  begin
    if receive_clk'event and receive_clk = '1' then
      if receive_rst = '1' then
        dual_edge_ff <= '0';
      else
        dual_edge_ff <= two_ff_sync(1);
      end if;
    end if;
  end process;

  -- dual edge detector enable signal output assignment
  edge_en <= two_ff_sync(1) xor dual_edge_ff;

end RTL;
