
package uvm_smoke_pkg;
  import uvm_pkg::*;

  class smoke_test extends uvm_test;
    `uvm_component_utils(smoke_test)

    function new(string name = "smoke_test",
                 uvm_component parent = null);
      super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
      phase.raise_objection(this);
      `uvm_info("UVM_SMOKE",
                "Minimal UVM test started successfully",
                UVM_LOW)
      phase.drop_objection(this);
    endtask
  endclass
endpackage

module uvm_smoke_test;
  import uvm_pkg::*;
  import uvm_smoke_pkg::*;

  initial begin
    run_test("smoke_test");
  end
endmodule
