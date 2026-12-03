library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use IEEE.MATH_REAL.ALL;

entity tb_cdc_word_sync is
  generic (
    WIDTH : integer := 24
          );
end tb_cdc_word_sync;

architecture tb of tb_cdc_word_sync is

  constant CLK_PERIOD_1 : time := 100 ns;
  constant CLK_PERIOD_2 : time := 37 ns;

  constant NUM_TESTS : integer := 1000;


  type t_test_vec is array(0 to NUM_TESTS-1) of std_logic_vector(WIDTH - 1 downto 0);
  signal test_vec : t_test_vec;

  signal src_clk : std_logic;
  signal dst_clk : std_logic;
  signal src_ready : std_logic;

  signal src_rst : std_logic;
  signal dst_rst : std_logic;
  signal dst_valid : std_logic;

  signal src_data : std_logic_vector(WIDTH - 1 downto 0);
  signal dst_data : std_logic_vector(WIDTH - 1 downto 0);
  signal src_valid : std_logic := '0';

  signal clk_select : std_logic;

  component cdc_word_sync is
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
  end component;

  impure function rand_arr_slv(vec_len, n_tests : integer) return t_test_vec is
    variable r : real;
    variable slv : std_logic_vector(vec_len - 1 downto 0);
    variable tests : t_test_vec;
    variable seed1, seed2 : positive := 999;
  begin
    for i in 0 to n_tests - 1 loop
      for j in slv'range loop
        uniform(seed1, seed2, r);
        slv(j) := '1' when r > 0.5 else '0';
      end loop;
        tests(i) := slv;
    end loop;
      return tests;
  end function;

  impure function rand_time(min_val, max_val : time; unit : time := ns) return time is
    variable r, r_scaled, min_real, max_real : real;
    variable seed1, seed2 : positive := 999;
  begin
    uniform(seed1, seed2, r);
    min_real := real(min_val / unit);
    max_real := real(max_val / unit);
    r_scaled := r * (max_real - min_real) +  min_real;
    return real(r_scaled) * unit;
  end function;

begin

src_clk_proc : process
begin
  src_clk <= '0';
  if clk_select = '0' then
    wait for CLK_PERIOD_1/2;
  else
    wait for CLK_PERIOD_2/2;
  end if;
  src_clk <= '1';
  if clk_select = '0' then
    wait for CLK_PERIOD_1/2;
  else
    wait for CLK_PERIOD_2/2;
  end if;
end process;

dst_clk_proc : process
begin
  dst_clk <= '0';
  if clk_select = '0' then
    wait for CLK_PERIOD_2/2;
  else
    wait for CLK_PERIOD_1/2;
  end if;
  dst_clk <= '1';
  if clk_select = '0' then
    wait for CLK_PERIOD_2/2;
  else
    wait for CLK_PERIOD_1/2;
  end if;
end process;

dut : entity work.cdc_word_sync
 generic map(
    WIDTH => 24
)
 port map(
    src_clk => src_clk,
    src_rst => src_rst,
    src_valid => src_valid,
    src_data => src_data,
    src_ready => src_ready,
    dst_clk => dst_clk,
    dst_rst => dst_rst,
    dst_valid => dst_valid,
    dst_data => dst_data
);

stim_proc : process
    variable src_clk_period : time; 
    variable dst_clk_period : time; 
begin

  test_vec <= rand_arr_slv(WIDTH, NUM_TESTS);

  for i in 0 to 1 loop
    if i = 0 then 
        clk_select <= '0';
        src_clk_period := CLK_PERIOD_1;
        dst_clk_period := CLK_PERIOD_2;
    else
        clk_select <= '1';
        src_clk_period := CLK_PERIOD_2;
        dst_clk_period := CLK_PERIOD_1;
    end if; 

    src_rst <= '1';
    dst_rst <= '1';

    if CLK_PERIOD_1 > CLK_PERIOD_2 then
      wait for CLK_PERIOD_2 * 4;
    else
      wait for CLK_PERIOD_1 * 4;
    end if;

    src_rst <= '0';
    dst_rst <= '0';

    wait until falling_edge(src_clk);
    wait until falling_edge(dst_clk);

    for i in 0 to NUM_TESTS - 1 loop
    
      if src_ready = '0' then 
        wait until src_ready = '1';
      end if;
      
      wait until falling_edge(src_clk);
      src_data <= test_vec(i);
      src_valid <= '1';
      wait until falling_edge(src_clk);
      src_valid <= '0';

      wait until dst_valid = '1';

      assert dst_data = test_vec(i)
        report "Word synchronization failure at: " & integer'image(i) & " expected " & to_hstring(test_vec(i)) & " got " & to_hstring(dst_data)
        severity failure;
      wait for rand_time(10 ns, 500 ns);
    end loop;

    if src_clk_period > dst_clk_period then
      wait until falling_edge(dst_clk);
    else
      wait until falling_edge(src_clk);
    end if;
  end loop;
  
  assert false 
    report "Testbench complete, all tests passed"
    severity failure;
end process;

process 
    variable test_num : integer := 0; 
    variable begin_time, end_time : time; 
    variable tmp_transfer : time;
    variable min_transfer, max_transfer : time;
begin
    wait until src_ready = '0'; 
    begin_time := now; 
    wait until src_ready = '1';
    end_time := now; 
    tmp_transfer := end_time - begin_time; 
    if test_num = 0 then
        max_transfer := tmp_transfer;
        min_transfer := tmp_transfer;
    else
        if tmp_transfer > max_transfer then
            max_transfer := tmp_transfer;
        end if;
        if tmp_transfer < min_transfer then
            min_transfer := tmp_transfer;
        end if;
    end if;
    test_num := test_num + 1;
    if test_num = NUM_TESTS then
        if clk_select = '0' then 
            report "With src_clk period: " & time'image(CLK_PERIOD_1) & " and dst_clk period: " & time'image(CLK_PERIOD_2) & LF &
            "Maximum simulated transfer delay: " & time'image(max_transfer) & " Minimum simulated transfer delay: " & time'image(min_transfer)
            severity note;
            wait until clk_select = '1';
            test_num := 0;
        else
            report "With src_clk period: " & time'image(CLK_PERIOD_2) & " and dst_clk period: " & time'image(CLK_PERIOD_1) & LF &
                    "Maximum simulated transfer delay: " & time'image(max_transfer) & " Minimum simulated transfer delay: " & time'image(min_transfer)
            severity note;
            wait;
        end if;
    end if;
end process;

end tb;
