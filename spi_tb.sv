`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date:
// Design Name: 
// Module Name: spi_tb
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: UVM Testbench for SPI Protocol
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

`include "uvm_macros.svh"
import uvm_pkg::*;

typedef enum bit [1:0] { readd =0, writed =1, rstd = 2}oper_mode;

class transaction extends uvm_sequence_item;


rand oper_mode op;
logic wr;
logic rst;
randc logic [7:0]addr;
randc logic [7:0]din;
logic [7:0]dout;
logic err;
logic done;

`uvm_object_utils_begin(transaction)
`uvm_field_int(wr,UVM_ALL_ON)
`uvm_field_int(rst,UVM_ALL_ON)
`uvm_field_int(addr,UVM_ALL_ON)
`uvm_field_int(din,UVM_ALL_ON)
`uvm_field_int(dout,UVM_ALL_ON)
`uvm_field_int(err,UVM_ALL_ON)
`uvm_field_int(done,UVM_ALL_ON)
`uvm_field_enum(oper_mode,op,UVM_ALL_ON)
`uvm_object_utils_end

constraint addrc {addr <=11;}
constraint addr_err {addr>31;}

function new(input string inst="transaction");
super.new(inst); 
endfunction



endclass

//Below sequence checks valid read data 
//For a valid address location, data from SPI memory is read from the address generated randomly by the 
class read_data extends uvm_sequence#(transaction);
  `uvm_object_utils(read_data)
  
  function new(input string inst="seq1");
    super.new(inst);
  endfunction
  
  transaction t;
  
  virtual task body();
    repeat(5)
      begin
        t=transaction::type_id::create("t");
        t.addrc.constraint_mode(1);
        t.addr_err.constraint_mode(0);
        start_item(t);  
        t.randomize();
        t.op=readd;
        finish_item(t);
      end
  endtask
endclass

//Below sequence checks valid write data
//Random data to be written is generated and it is writted to a valid random generated address

class write_data extends uvm_sequence#(transaction);
  `uvm_object_utils(write_data)
  
  function new(input string inst="seq2");
    super.new(inst);
  endfunction
  
  transaction t;
  
  virtual task body();
    repeat(5)
    begin
      t=transaction::type_id::create("t");
      t.addrc.constraint_mode(1);
      t.addr_err.constraint_mode(0);
      start_item(t);
      t.randomize();
      t.op=writed;
      finish_item(t);
    end
  endtask
endclass

//Below sequence checks if data is written for invalid address location

class write_err extends uvm_sequence#(transaction);
  `uvm_object_utils(write_err)
  
  function new(input string inst="seq3");
    super.new(inst);
  endfunction
  
  transaction t;
  
  virtual task body();
    repeat(5)
     begin
       t=transaction::type_id::create("t");
       t.addrc.constraint_mode(0);
       t.addr_err.constraint_mode(1);
       start_item(t);
       t.randomize();
       t.op=writed;
       finish_item(t);
     end
  endtask
endclass

//Below sequence checks if data is read from memory for invalid address location

class read_err extends uvm_sequence#(transaction);
  `uvm_object_utils(read_err)
  
  function new(input string inst="seq4");
    super.new(inst);
  endfunction
  
  transaction t;
  
  virtual task body();
    repeat(5)
     begin
       t=transaction::type_id::create("t");
       t.addrc.constraint_mode(0);
       t.addr_err.constraint_mode(1);
       start_item(t);
       t.randomize();
       t.op=readd;
       finish_item(t);
     end
  endtask
endclass
      
//Below sequence resets the DUT
class rst_dut extends uvm_sequence#(transaction);
  `uvm_object_utils(rst_dut)
  
  function new(input string inst="seq5");
    super.new(inst);
  endfunction
  
  transaction t;
  
  virtual task body();
    repeat(5)
     begin
       t=transaction::type_id::create("t");
       t.addrc.constraint_mode(1);
       t.addr_err.constraint_mode(0);
       start_item(t);
       t.randomize();
       t.op=rstd;
       finish_item(t);
     end
  endtask
endclass
      
//Below sequence checks bulk operation of read and write

class bulk extends uvm_sequence#(transaction);
  `uvm_object_utils(bulk)
  
  function new(input string inst="seq6");
    super.new(inst);
  endfunction
  
  transaction t;
  
  virtual task body();
    repeat(10)
     begin
       t=transaction::type_id::create("t");
       t.addrc.constraint_mode(1);
       t.addr_err.constraint_mode(0);
       start_item(t);
       t.randomize();
       t.op=writed;
       finish_item(t);
     end
    
    repeat(10)
     begin
       t=transaction::type_id::create("t");
       t.addrc.constraint_mode(1);
       t.addr_err.constraint_mode(0);
       start_item(t);
       t.randomize();
       t.op=readd;
       finish_item(t);
     end
  endtask
endclass      
      
//Driver drives the data received from sequencer to the DUT signals
//Driver gets a handle to the interface and drives the DUT signals with the help of the interface
//Driver decodes the transaction's operation mode and based on the operation mode, drives data accordingly
//If Driver decodes reset operation, driver asserts the reset pin of the DUT high
//If Driver decodes write operation, driver drives the din and addr signals of SPI Master. Driver asserts write pin high for Master
//If Driver decodes read operation, driver drives address pin of SPI Master. Driver de-asserts write pin for Master.
//To maintain synchronous flow of all the components, Driver will keep driving the DUT for an extra clock tick
//Driver only proceeds for the next transaction when Slave asserts done high, which means slave has received the data


class driver extends uvm_driver#(transaction);
  `uvm_component_utils(driver)
  
  function new(input string inst="driver",uvm_component parent=null);
    super.new(inst,parent);
  endfunction
  
  virtual spi_i sif;
  transaction dc; //driver stores data received from sequencer
  
  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    dc=transaction::type_id::create("dc",this);
    if(!uvm_config_db#(virtual spi_i)::get(this,"","sif",sif))
      `uvm_error("DRV","Unable to get access to Interface");
  endfunction
  
  virtual task drive();
   forever begin
     seq_item_port.get_next_item(dc);
     if(dc.op == rstd)
       begin
       sif.rst<=1'b1; //actively drive reset pin high 
         @(posedge sif.clk);
       end
     else if(dc.op == writed)
       begin
       sif.rst<=1'b0;
       sif.wr<=1'b1;
       sif.addr<=dc.addr;
       sif.din<=dc.din;
       @(posedge sif.clk);
         `uvm_info("DRV", $sformatf("mode : Write-> addr:%0d din:%0d", sif.addr, sif.din), UVM_NONE);
       @(posedge sif.done);
       end
     else if(dc.op == readd)
       begin
      sif.rst<=1'b0;
      sif.addr<=dc.addr;
      @(posedge sif.clk);
         `uvm_info("DRV", $sformatf("mode : Read ->addr:%0d din:%0d", sif.addr, sif.din), UVM_NONE);
      @(posedge sif.done);
       end
     seq_item_port.item_done();
   end
     endtask
     
     virtual task run_phase(uvm_phase phase);
       drive();
     endtask
     endclass
     
//Monitor waits for 1 +ve clock tick to maintain the sync with the driver
//Monitor waits after done pin of slave is high to collect the data which means that monitor waits until slave has received data from master
//Monitor gets access to interface
//Monitor sends the data to scoreboard via an analysis port

     class monitor extends uvm_monitor;
       `uvm_component_utils(monitor)
       
       function new(input string inst="mon",uvm_component parent);
         super.new(inst,parent);
       endfunction
       
   virtual spi_i sif;
       uvm_analysis_port#(transaction) send;
       transaction dr; //collecting data response and storing it
       
       virtual function void build_phase(uvm_phase phase);
         super.build_phase(phase);
         if(!uvm_config_db#(virtual spi_i)::get(this,"","sif",sif))
           `uvm_error("MON","Unable to get handle to interface");
         dr=transaction::type_id::create("dr");
         send=new("send",this);
       endfunction
       
       virtual task run_phase(uvm_phase phase);
        forever begin
          @(posedge sif.clk);
          if(sif.rst)
           begin
           dr.op =rstd;
          `uvm_info("MON", "SYSTEM RESET DETECTED", UVM_NONE);
             send.write(dr);
           end
          else if(!sif.rst && sif.wr)
           begin
           dr.op=writed;
           dr.din=sif.din;
           dr.addr=sif.addr;
           dr.wr=sif.wr;
           dr.err=sif.err;
             `uvm_info("MON", $sformatf("DATA WRITE ->addr:%0d data:%0d err:%0d",dr.addr,dr.din,dr.err), UVM_NONE); 
             send.write(dr);
           end
          else if (!sif.rst && !sif.wr)
         begin
           @(posedge sif.done);
          dr.op     = readd; 
          dr.addr   = sif.addr;
          dr.err    = sif.err;
          dr.dout   = sif.dout; 
           `uvm_info("MON", $sformatf("DATA READ ->addr:%0d data:%0d slverr:%0d",dr.addr,dr.dout,dr.err), UVM_NONE); 
           send.write(dr);
         end
    
    end
   endtask 
 
endclass 
  
     
     class scoreboard extends uvm_scoreboard;
       `uvm_component_utils(scoreboard)
       
       function new(input string inst="sco", uvm_component parent=null);
         super.new(inst,parent);
       endfunction   
       
       uvm_analysis_imp#(transaction,scoreboard) rcv;
       bit[7:0] mem[32]='{default:0};
       bit [31:0] addr    = 0;
       bit [31:0] data_rd = 0;
       
       virtual function void build_phase(uvm_phase phase);
         super.build_phase(phase);
         rcv=new("rcv",this);
       endfunction
       
       virtual function void write(transaction tr);
         if(tr.op == rstd)
           `uvm_info("SCO","SYSTEM RESET DETECTED",UVM_NONE)
           else if(tr.op == writed)
            begin
              if(tr.err ==1'b1)
                begin
                  `uvm_info("SCO","ERROR DURING WRITE OPERATION",UVM_NONE);
                end
              else
                begin
              mem[tr.addr] = tr.din;
                  `uvm_info("SCO", $sformatf("DATA WRITE OP-> addr:%0d, wdata:%0d mem_wr:%0d",tr.addr,tr.din, mem[tr.addr]), UVM_NONE);
                end
            end
                else if(tr.op == readd)  
               begin
                 if(tr.err == 1'b1)
                   begin
                     `uvm_info("SCO","ERROR DURING READ OPERATION",UVM_NONE);  
                   end
                 else
                   begin
                     data_rd =mem[tr.addr];
                     if(data_rd == tr.dout)
               `uvm_info("SCO", $sformatf("DATA MATCHED : addr:%0d, rdata:%0d",tr.addr,tr.dout), UVM_NONE)
                         else
                           `uvm_info("SCO",$sformatf("TEST FAILED : addr:%0d, rdata:%0d data_rd_mem:%0d",tr.addr,tr.dout,data_rd), UVM_NONE) 
                end
 
      end
                           endfunction
                           endclass     
       
       
    class agent extends uvm_agent;
       `uvm_component_utils(agent)
       
       function new(input string inst="agent", uvm_component parent=null);
         super.new(inst,parent);
       endfunction
       
     driver d;
     monitor m;
       uvm_sequencer#(transaction) seqr;
       
       virtual function void build_phase(uvm_phase phase);
         super.build_phase(phase);
         d=driver::type_id::create("d",this);
         m=monitor::type_id::create("m",this);
         seqr=uvm_sequencer#(transaction)::type_id::create("seqr",this);
       endfunction
       
       virtual function void connect_phase(uvm_phase phase);
         super.connect_phase(phase);
         d.seq_item_port.connect(seqr.seq_item_export);
       endfunction
       
     endclass
     
     class env extends uvm_env;
       `uvm_component_utils(env)
       
     agent a;
     scoreboard s;
    
       function new(input string inst="env", uvm_component c);
         super.new(inst,c);
       endfunction
       
      virtual function void build_phase(uvm_phase phase);
         super.build_phase(phase);
        a=agent::type_id::create("a",this);
        s=scoreboard::type_id::create("s",this); 
      endfunction
       
     virtual function void connect_phase(uvm_phase phase);
         super.connect_phase(phase);
       a.m.send.connect(s.rcv);
       endfunction  
     endclass
     
     
 class test extends uvm_test;
   `uvm_component_utils(test)
   
   function new(input string inst="test", uvm_component c);
         super.new(inst,c);
       endfunction
                       
   env e;
   read_data rd;
   write_data wseq;
   read_err rer;
   write_err wer;
   rst_dut rdut;
   bulk bseq;
                       
   virtual function void build_phase(uvm_phase phase);
     super.build_phase(phase);
     
     e=env::type_id::create("e",this);
     rd = read_data::type_id::create("rd");
     wseq = write_data::type_id::create("wseq");
     wer=write_err::type_id::create("wer");
     rer=read_err::type_id::create("rer");
     rdut=rst_dut::type_id::create("rdut");
     bseq=bulk::type_id::create("bseq");
   endfunction
   
   virtual task run_phase(uvm_phase phase);
     phase.raise_objection(this);
     rd.start(e.a.seqr);
     #20; //drain time
     wseq.start(e.a.seqr);
     #30;
     bseq.start(e.a.seqr);
     #40;
     wer.start(e.a.seqr);
     #30;
     phase.drop_objection(this);
   endtask
   
 endclass    
                       
                     
                     
module spi_tb;
  
  
  spi_i sif();
  
  spi_top dut (.wr(sif.wr), .clk(sif.clk), .rst(sif.rst), .addr(sif.addr), .din(sif.din), .dout(sif.dout), .done(sif.done), .err(sif.err));
  
  initial begin
    sif.clk <= 0;
  end
 
  always #10 sif.clk <= ~sif.clk;
 
  
  
  initial begin
    uvm_config_db#(virtual spi_i)::set(null, "*", "sif", sif);
    run_test("test");
   end
  
  
  initial begin
    $dumpfile("dump.vcd");
    $dumpvars;
  end
 
  
endmodule



