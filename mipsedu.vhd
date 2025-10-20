
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_unsigned.ALL;
use IEEE.NUMERIC_STD.ALL;


-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;


entity mipsedu is
	port (mclk : in std_logic; 
			rst: in std_logic;
			result: out std_logic_vector(7 downto 0));

end mipsedu;

architecture Behavioral of mipsedu is

	type imem_array is array (0 to 63) of std_logic_vector (7 downto 0);
   signal imem : imem_array := (OTHERS => (OTHERS => '0'));
	
	 type rf_array is array (0 to 31) of std_logic_vector (31 downto 0);
    signal RF : rf_array := (OTHERS => (OTHERS => '0'));	
	
	signal PC, PC_next : std_logic_vector(5 downto 0) :=  (OTHERS => '0');
	signal instr : std_logic_vector(31 downto 0) :=  (OTHERS => '0');
	signal PCplus4 : std_logic_vector(5 downto 0) :=  (OTHERS => '0');	
	signal PC_Branch : std_logic_vector(5 downto 0) :=  (OTHERS => '0');
	signal JumpAddr : std_logic_vector(5 downto 0) :=  (OTHERS => '0'); -- PC Next Value for Jump
	signal PCBrNext : std_logic_vector(5 downto 0) :=  (OTHERS => '0'); -- PC Next value for Branch 

	
	signal Imm : std_logic_vector(31 downto 0) :=  (OTHERS => '0');
   signal ShiftLeft2  : std_logic_vector(31 downto 0) :=  (OTHERS => '0');
	
	signal regWr : std_logic := '0'; -- Write Enable
	signal RW   : std_logic_vector(4 downto 0) :=   (OTHERS => '0'); -- Reg Dest (rd)
	signal RB   : std_logic_vector(4 downto 0) :=   (OTHERS => '0'); -- Reg Target (rt)
	signal RA   : std_logic_vector(4 downto 0) :=   (OTHERS => '0'); -- Reg Source (rs)
	signal BusW : std_logic_vector(31 downto 0) :=  (OTHERS => '0'); -- Wire Data
	signal BusA : std_logic_vector(31 downto 0) :=  (OTHERS => '0'); -- Read Data 1
	signal BusB : std_logic_vector(31 downto 0) :=  (OTHERS => '0'); -- Read Data 2

	signal A : std_logic_vector(31 downto 0) :=  (OTHERS => '0'); -- Operand 1
	signal B : std_logic_vector(31 downto 0) :=  (OTHERS => '0'); -- Operand 2
	signal aluRes : std_logic_vector(31 downto 0) :=  (OTHERS => '0'); -- Operation Result 
	signal aluCtrl : std_logic_vector(3 downto 0) :=  (OTHERS => '0'); -- Operation Code
	signal ALUSrc : std_logic := '0'; -- Select 2-nd Operand
	signal RegDst : std_logic := '0'; -- Select Destination Register
	signal Zero : std_logic :=  '0'; -- Zero Flag
	signal BrEq : std_logic :=  '0'; -- Branch Equal Flag
	signal BrNotEq : std_logic :=  '0'; -- Branch Not Equal Flag
	signal PCSrc : std_logic :=  '0'; -- PC Branch Flag
	signal Jump : std_logic :=  '0'; -- PC Jump Flag

	
	
	 type dmem_array is array (0 to 63) of std_logic_vector (7 downto 0);
    signal DataMem : dmem_array := (OTHERS => (OTHERS => '0'));
	 signal MemAddress			: std_logic_vector(5 downto 0);
	 signal WriteData 			: std_logic_vector(31 downto 0);	 
	 signal ReadData 				: std_logic_vector(31 downto 0);	 
	 signal MemWrite 				: std_logic;
	 signal MemRead				: std_logic;
	 
	 signal MemtoReg : std_logic := '0';--select datamem mux

	 signal clk   : std_logic;
	 signal count : std_logic_vector(26 downto 0) := (others=>'0');
	 

begin

 imem(4)  <= "00100000";
 imem(5)  <= "01010000";
 imem(6)  <= "00001001";
 imem(7)  <= "00000001"; -- ADD R10, R8, R9 (R10 = R8 + R9)
 
 imem(8)  <= "00100010";
 imem(9)  <= "01010000";
 imem(10) <= "00001001";
 imem(11) <= "00000001"; -- SUB R10, R8, R9 (R10 = R8 - R9) 
 
 imem(12) <= "00001010";
 imem(13) <= "00000000";
 imem(14) <= "00001001";
 imem(15) <= "00100001"; -- ADDI R9, R8, 10 (R9 = R8 + 10)
 
 imem(16) <= "00001000";
 imem(17) <= "00000000";
 imem(18) <= "00101000";
 imem(19) <= "10001101"; -- LW R8, R9, 8 (R8 = MEM[R9 + 8])
 
 imem(20) <= "00001001";
 imem(21) <= "00000000";
 imem(22) <= "00101000";
 imem(23) <= "10101101"; -- SW R8, R9, 9 (MEM[R9 + 9] = R8)
 
 imem(24) <= "11111011";
 imem(25) <= "11111111";
 imem(26) <= "01001000";
 imem(27) <= "00010001"; -- BEQ R10, R8, -5 (if R10 == R8 then PC = PC + 4 - 5)
 
 imem(28) <= "00000010";
 imem(29) <= "00000000";
 imem(30) <= "00000000";
 imem(31) <= "00001000"; -- J 2 ( PC = 2 )
 
 
 
-- 000100
-- 100011 01001 01000 0000000000001000-lw

 	process (mclk) --DIV
	begin
		if (mclk='1' and mclk'event) then
			count <= count + 1;
		end if;
	end process;
	
	clk <= count(0);  --26 - 0
 
 
   process(clk)			--PC
	begin
		if (rst = '1') then
			PC <= (OTHERS => '0');
		elsif rising_edge(clk) then
			PC <= PC_next;
						
		end if;
	end process;	
	 
	PCplus4 <= PC + 4;
	PCBrNext <= PC_Branch when PCsrc = '1' else PCplus4;
	PCSrc <= (BrNotEq and not Zero) or (Zero and BrEq) ;
	
	JumpAddr <= instr(3 downto 0) & "00"; -- Shift left 2
	
	PC_Next <= JumpAddr when Jump = '1' else PCBrNext;
	 	 
	process (PC)      	--INSTRUCTION MEMORY
   begin
			instr(7 downto 0)   <= imem(to_integer(unsigned(PC)));
			instr(15 downto 8)  <= imem(to_integer(unsigned(PC+1)));
			instr(23 downto 16) <= imem(to_integer(unsigned(PC+2)));
			instr(31 downto 24) <= imem(to_integer(unsigned(PC+3)));
   end process;	


	process (clk, rst, regWr, RW, RB, RA, BusW)	--Register File
   begin			
	      BusA <= RF(to_integer(unsigned(RA)));
			BusB <= RF(to_integer(unsigned(RB)));	
		if (rst = '1') then
			RF(8)  <= x"00000005";
			RF(9)  <= "00000000000000000000000000000110";
			RF(10) <= "00000000000000000000000000000101";
			
	   elsif (clk'event and clk = '1') then
			if regWr = '1' then
				RF(to_integer(unsigned(RW))) <= BusW(31 downto 0);
			end if;
	  	end if;
   end process;  

	RA <= instr(25 downto 21);
	RB <= instr(20 downto 16);
	RW <= instr(15 downto 11) when RegDst = '0' else instr(20 downto 16); -- Select Destination Register Address
	
	Imm <= (31 downto 16 => instr(15)) & instr(15 downto 0); -- Sign Extend
	ShiftLeft2 <= Imm(29 downto 0) & "00" ;
	PC_Branch <= PCplus4 + ShiftLeft2(5 downto 0);
	
	
   
	--ALU
process (aluCtrl, A, B) is
	begin		
		case(aluCtrl) is
			when "0000" => --AND			
				aluRes(31 downto 0) <= A and B;
			when "0001" => -- OR
				aluRes(31 downto 0) <= A or B;
			when "0010" => --XOR
				aluRes(31 downto 0) <= A xor B;
			when "0011" => --NOR
				aluRes(31 downto 0) <= A nor B;
			when "0100" => --ADD
				aluRes(31 downto 0) <= A + B;
			when "1100" => --SUB
				aluRes(31 downto 0) <= A - B; --- substract ??????
			when "1101" => --SLT
				aluRes(31 downto 0) <= A - B; --- ????????
			when others =>				
		end case;
	end process;
	
	zero <= not (aluRes(31) or aluRes(30) or aluRes(29) or aluRes(28) or aluRes(27) or aluRes(26) or aluRes(25) or aluRes(24) or aluRes(23) or aluRes(22) or aluRes(21) or aluRes(20) or aluRes(19) or aluRes(18) or aluRes(17) or aluRes(16) or
						aluRes(15) or aluRes(14) or aluRes(13) or aluRes(12) or aluRes(11) or aluRes(10) or aluRes(9) or aluRes(8) or aluRes(7) or aluRes(6) or aluRes(5) or aluRes(4) or aluRes(3) or aluRes(2) or aluRes(1) or aluRes(0));
	
	
	A <= BusA;
	B <= BusB when ALUSrc = '0' else Imm;
	
	BusW <= aluRes when MemtoReg ='0' else ReadData;
	
	WriteData <= BusB;

process(instr) 	--CONTROL (Decode Instruction and Generate Control Signals)	
	begin
			
		if (instr(31 downto 26) = "000000") then			
			case (instr(5 downto 0)) is
				when "100000" => aluCtrl <= "0100"; -- ADD
				when "100100" => aluCtrl <= "0000"; -- AND
				when "100111" => aluCtrl <= "0011"; -- NOR
				when "100101" => aluCtrl <= "0001"; -- OR
				when "100010" => aluCtrl <= "1100"; -- SUB
				when "100011" => aluCtrl <= "1100"; -- SUBU
				when "100110" => aluCtrl <= "0010"; -- XOR
				when "101010" => aluCtrl <= "1101"; -- SLT
				when others =>				
			end case;
			ALUSrc <= '0';
			RegDst <= '0';
			regWr <= '1';
			MemtoReg <='0';
			MemRead <= '0';
		   MemWrite <='0';
			BrEq <='0';
			BrNotEq <='0';
			Jump <= '0';
			
		elsif (instr(31 downto 29) = "001") then		
			case (instr(28 downto 26)) is
				when "000" => aluCtrl <= "0100"; -- ADDI
				when "100" => aluCtrl <= "0000"; -- ANDI
				when "101" => aluCtrl <= "0001"; -- ORI
				when "110" => aluCtrl <= "1100"; -- XORI
				when "010" => aluCtrl <= "1101"; -- SLTI
				when others =>				
			end case;
			ALUSrc <= '1';
			RegDst <= '1';
			MemtoReg <='0';
			MemRead <= '0';
		   MemWrite <='0';
	  	   BrEq <='0';
			BrNotEq <='0';		
		   Jump <= '0';
			
		elsif (instr(31 downto 26) = "100011") then		-- LW
				 aluCtrl <= "0100"; 
				 ALUSrc <= '1';
				 RegDst <= '1';
				 MemtoReg <='1';
				 MemRead <= '1';
				 MemWrite <='0';
				 BrEq <='0';
				 BrNotEq <='0';
				 Jump <= '0';
				 
		--- .............
		
		elsif (instr(31 downto 26) = "101011") then		-- SW
				 aluCtrl <= "0100"; 
				 ALUSrc <= '1';
				 RegDst <= '0';
				 MemtoReg <='0';
				  MemRead <= '0';
				 MemWrite <='1';
				 BrEq <='0';
				 BrNotEq <='0';
				 Jump <= '0';
				 
		--- .............
		elsif (instr(31 downto 26) = "000100") then		-- BEQ
				 aluCtrl <= "1100"; 
				 ALUSrc <= '0';
				 RegDst <= '0';
				 MemtoReg <='0';
				 MemRead <= '0';
				 MemWrite <='0';
				 BrEq <='1';
				 BrNotEq <='0';
				 Jump <= '0';
				 
		--- .............
		
		elsif (instr(31 downto 26) = "000101") then		-- BNE
				 aluCtrl <= "1100"; 
				 ALUSrc <= '0';
				 RegDst <= '0';
				 MemtoReg <='0';
				 MemRead <= '0';
				 MemWrite <='0';
				 BrEq <='0';
				 BrNotEq <='1';
				 Jump <= '0';
				 
		--- .............
		
		
		elsif (instr(31 downto 26) = "000010") then		-- Jump
				 aluCtrl <= "1100"; -- Don't care
				 ALUSrc <= '0';
				 RegDst <= '0';
				 MemtoReg <= '0';
				 MemRead <= '0';
				 MemWrite <= '0';
				 BrEq <= '0';
				 BrNotEq <= '0';
				 Jump <= '1';
				 
		--- .............		
		end if;
		
end process;			
	 MemAddress <= aluRes(5 downto 0);
--Data memory
	process ( MemWrite, MemRead, rst, MemAddress)
   begin		
			if (rst = '1') then
				DataMem <= (OTHERS => (OTHERS => '0'));
				DataMem(3) <= "00000110";
				DataMem(4) <= "00000101";
				DataMem(5) <= "00000110";
				DataMem(6) <= "00000111";
				DataMem(23)<= "00000100";
				DataMem(24)<= "00000000";
				DataMem(25)<= "00000000";
				DataMem(26)<= "00000000";
			elsif (MemRead = '1') then
				ReadData(7 downto 0) <= DataMem(to_integer(unsigned(MemAddress)));
				 ReadData(15 downto 8) <= DataMem(to_integer(unsigned(MemAddress + 1)));
				  ReadData(23 downto 16) <= DataMem(to_integer(unsigned(MemAddress + 2)));
				   ReadData(31 downto 24) <= DataMem(to_integer(unsigned(MemAddress + 3)));
			elsif(MemWrite = '1') then
			--	if(falling_edge(clk)) then 
				   DataMem(to_integer(unsigned(MemAddress))) <= WriteData(7 downto 0);
					 DataMem(to_integer(unsigned(MemAddress + 1))) <= WriteData(15 downto 8);
					  DataMem(to_integer(unsigned(MemAddress + 2))) <= WriteData(23 downto 16);
					   DataMem(to_integer(unsigned(MemAddress + 3))) <= WriteData(31 downto 24);
						
					
				--end if;
			end if;
   end process;  	

	result(5 downto 0) <= PC;

end Behavioral;

