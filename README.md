# Analog_Devices_Assessment
Coding assessment performed for Analog Devices designing and testing two digital systesms using Xilinix Vivado Design Suite with VHDL 2008.

## Clock Domain Crossing Word Synchronization 

<img width="480" height="280" alt="image" src="./imgs/cdc_entity.png"/> 
<img width="480" height="280" alt="image" src="./imgs/cdc_fsm.png"/>

<img width="960" height="540" alt="image" src="./imgs/cdc_rtl_diagram.png"/>

### A paragraph on which signals in your design go through synchronizers and which don't, and what could go wrong if you put each bit of `src_data` through its own two flip-flop synchronizer instead.

The dual edge detector in the destination clock domain is always enabled and therefore it's input must be synchronized to prevent a metastable value from propagating in. 
The same goes for the acknowledgement signal coming back into the source clock domain indicating to the state machine that the data has been received and the system is ready to sample new data. There is no reason to synchronize the data unless it could be sampled at a time where it is indeterminate. The output from the destination domain edge detector only pulsed high for one `DST_CLK_PERIOD` 2-3 `dst_clk` cycles after the output of the `src_data` is ready to be sampled. This ensures that new data is being sampled and only when it is stable. If the synchronization logic was moved to each bit of the data, instead of the destination side seeing the data before the enable signal, the enable would be seen too early (i.e before the new data arrives) causing old data to be sampled.

### How long one transfer takes in your design, from the word being accepted to `src_ready` going high again. Work it out by hand first as a range of `src_clk` and `dst_clk` cycles, and then measure it in simulation at two clock ratios. Do your measurements fall in your range? If not, why do you think that is?

The range of time one transfer takes can be calculated as 2 times the source clock period + the phase shift from moving from the source clock domain to the destination clock domain + 2 times the destination clock period + the phase shift from moving back to the source clock domain from the destination clock domain.

$$
\displaystyle Transmission Time = 2 \times T_{dst} + 2 \times T_{src} + \Delta Phase_{src\_to\_dst} \times T_{dst} + \Delta Phase_{dst\_to\_src} \times T_{dst}
$$

For example given $T_{src} = 100 ns$ and $T_{dst} = 37 ns$ gives a transmission time range of: 

$$
\displaystyle Transmission Time = 2 \times 37 ns + 2 \times 100 ns + (0 ns, 37 ns] + (0 ns, 37 ns] = (274 ns, 411 ns]
$$

Using a process to measure the maximum and minimum simulated transfer times resulted in: 

```
Note: With src_clk period: 100000 ps and dst_clk period: 37000 ps
Maximum simulated transfer delay: 400000 ps Minimum simulated transfer delay: 300000 ps
Time: 700018500 ps  Iteration: 4  Process: /tb_cdc_word_sync/line__198  File: /home/Sol/analog_devices_assessment/cdc_word_sync/sources/tb_cdc_word_sync.vhd
Note: With src_clk period: 37000 ps and dst_clk period: 100000 ps
Maximum simulated transfer delay: 370000 ps Minimum simulated transfer delay: 296000 ps
```

This difference in the calculated versus simulated values can be attributed to the number of tests being ran, the ratio of the chosen clock frequencies, and simulator optimizations. Because the measurement is being done from edge to edge in the source clock domain the delay is going to be a number of source domain cycles. The resulting simulated values do fall in the calculated range verifying the results.  


<img width="1080" height="320" alt="image" src="./imgs/example_wave_snippet.png"/> 

<img width="1080" height="280" alt="image" src="./imgs/vivado_elaboration.png"/> 

