-incdir ../top
-incdir ../agent
-incdir ../env
-incdir ../tests

// Projeto
../top/top_pkg.sv


// Interfaces

../top/rsa_if.sv
../agent/apb_if.sv

// Packages de cada ambiente

../agent/agent_pkg.sv
../env/env_pkg.sv
../tests/test_pkg.sv

//Caminho até o DUT


//Dá pra configurar isso como um tamanho fixo de variável?
//../../designs/sv/apb_rsa_32b/ 

../../../designs/sv/apb_rsa_32b/01_apb_rsa_pkg.sv
../../../designs/sv/apb_rsa_32b/02_rsa_core_32b.sv 
../../../designs/sv/apb_rsa_32b/03_reg_file.sv 
../../../designs/sv/apb_rsa_32b/04_fsm_reg_file.sv 
../../../designs/sv/apb_rsa_32b/05_fsm_reg.sv 
../../../designs/sv/apb_rsa_32b/06_top_apb_rsa.sv 

// Harness e top
../top/top_th.sv
../top/top.sv
