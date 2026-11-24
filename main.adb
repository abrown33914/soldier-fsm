with Ada.Text_IO;         use Ada.Text_IO;
with Ada.Integer_Text_IO; use Ada.Integer_Text_IO;

procedure Starter is

   type Seed_Type is range 0 .. 2**47;

   procedure Add_To (Total : in out Integer; Amount : in Integer) is
   begin
      Total := Total + Amount;
   end Add_To;

   procedure Run is
      Seed_In, N : Integer;
      Seed       : Seed_Type;
      Total      : Integer := 10;
   begin
      Get (Seed_In);
      Get (N);
      Seed := Seed_Type (Seed_In);
      Add_To (Total, 3);
      Put_Line ("seed" & Seed_Type'Image (Seed) & " n" & Integer'Image (N)
                & " total" & Integer'Image (Total));
      Put (N, Width => 5);
      Put_Line (" HOMING");
   end Run;

begin
   Run;
end Starter;