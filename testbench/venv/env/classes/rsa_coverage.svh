class rsa_coverage #(type cfg = cfg_default) extends uvm_subscriber #(seq_item #(cfg));
  `uvm_component_param_utils(rsa_coverage #(cfg))

  bit [cfg::DATA_WIDTH-1:0] msg, exp, mod;
  bit busy;

  covergroup cg_access with function sample(seq_item #(cfg) t);
    option.per_instance = 1;

    cp_addr: coverpoint t.addr_s {
      bins ctrl     = {CTRL_ADDR};
      bins status   = {STATUS_ADDR};
      bins ier      = {IER_ADDR};
      bins msg      = {MSG_ADDR};
      bins exp      = {EXP_ADDR};
      bins mod      = {MOD_ADDR};
      bins result   = {RESULT_ADDR};
      bins id       = {ID_ADDR};
      bins reserved = {[12'h020:$]};
    }

    cp_dir: coverpoint t.write_s {
      bins read  = {0};
      bins write = {1};
    }

    x_addr_dir: cross cp_addr, cp_dir;

    cp_err: coverpoint t.slv_error {
      bins ok  = {0};
      bins err = {1};
    }

    cp_rejected: coverpoint t.addr_s iff (t.write_s && t.slv_error) {
      bins ctrl     = {CTRL_ADDR};
      bins msg      = {MSG_ADDR};
      bins exp      = {EXP_ADDR};
      bins mod      = {MOD_ADDR};
      bins result   = {RESULT_ADDR};
      bins id       = {ID_ADDR};
      bins reserved = {[12'h020:$]};
    }

    cp_ctrl_cmd: coverpoint t.data_s[1:0] iff (t.write_s && t.addr_s == CTRL_ADDR) {
      bins none  = {2'b00};
      bins start = {2'b01};
      bins srst  = {2'b10};
      bins both  = {2'b11};
    }

    x_ctrl_err: cross cp_ctrl_cmd, cp_err {
      ignore_bins impossivel = binsof(cp_err.err) && !binsof(cp_ctrl_cmd.start);
    }

    cp_status_rd: coverpoint t.data_s[2:0] iff (!t.write_s && t.addr_s == STATUS_ADDR) {
      bins idle  = {3'b000};
      bins busy  = {3'b001};
      bins done  = {3'b010};
      bins error = {3'b100};
    }

    cp_status_w1c: coverpoint t.data_s[2:1] iff (t.write_s && t.addr_s == STATUS_ADDR) {
      bins none        = {2'b00};
      bins clear_done  = {2'b01};
      bins clear_error = {2'b10};
      bins clear_both  = {2'b11};
    }

    cp_ier_wr: coverpoint t.data_s[1:0] iff (t.write_s && t.addr_s == IER_ADDR) {
      bins none     = {2'b00};
      bins done_ie  = {2'b01};
      bins err_ie   = {2'b10};
      bins both_ie  = {2'b11};
    }
  endgroup

  covergroup cg_op with function sample(bit [cfg::DATA_WIDTH-1:0] m, e, n);
    option.per_instance = 1;

    cp_exp: coverpoint e {
      bins zero    = {0};
      bins one     = {1};
      bins e_small = {[2:15]};
      bins e_mid   = {[16:255]};
      bins e_large = {[256:$]};
    }

    cp_mod_zero: coverpoint (n == 0) {
      bins nonzero = {0};
      bins zero    = {1};
    }

    cp_m_vs_n: coverpoint (m >= n) iff (n != 0) {
      bins m_lt_n = {0};
      bins m_ge_n = {1};
    }
  endgroup

  covergroup cg_busy with function sample(seq_item #(cfg) t);
    option.per_instance = 1;

    cp_operand_busy: coverpoint t.addr_s {
      bins msg = {MSG_ADDR};
      bins exp = {EXP_ADDR};
      bins mod = {MOD_ADDR};
    }

    cp_cmd_busy: coverpoint t.data_s[1:0] iff (t.addr_s == CTRL_ADDR) {
      bins start = {2'b01};
      bins srst  = {2'b10};
    }
  endgroup

  extern function new(string name = "rsa_coverage", uvm_component parent = null);
  extern virtual function void write(seq_item #(cfg) t);

endclass : rsa_coverage


function rsa_coverage::new(string name = "rsa_coverage", uvm_component parent = null);
  super.new(name, parent);
  cg_access = new();
  cg_op     = new();
  cg_busy   = new();

  cg_access.set_inst_name({get_full_name(), ".cg_access"});
  cg_op.set_inst_name    ({get_full_name(), ".cg_op"});
  cg_busy.set_inst_name  ({get_full_name(), ".cg_busy"});
endfunction : new


function void rsa_coverage::write(seq_item #(cfg) t);
  cg_access.sample(t);

  if (busy && t.write_s)
    cg_busy.sample(t);

  if (t.write_s && !t.slv_error) begin
    case (t.addr_s)
      MSG_ADDR:  msg = t.data_s;
      EXP_ADDR:  exp = t.data_s;
      MOD_ADDR:  mod = t.data_s;
      CTRL_ADDR: if (t.data_s[0] && !t.data_s[1])
                   cg_op.sample(msg, exp, mod);
      default: ;
    endcase
  end

  if (t.write_s && t.addr_s == CTRL_ADDR) begin
    if (t.data_s[1])
      busy = 0;
    else if (t.data_s[0] && !t.slv_error)
      busy = 1;
  end

  if (!t.write_s && t.addr_s == STATUS_ADDR)
    busy = t.data_s[0];
endfunction : write