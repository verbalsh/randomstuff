with Ada.Exceptions;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with Directory_List;
with Note_Loader;
with Terminal;

procedure File_Browser is

   use Ada.Strings;
   use Ada.Strings.Fixed;
   use Ada.Strings.Unbounded;
   use Ada.Text_IO;

   Files : constant Directory_List.File_Names := Directory_List.Read_Files;

   Current : Directory_List.File_Index := Files'First;
   Running : Boolean := True;

   function Note_Path (File_Name : String) return String is
   begin
      return File_Name & ".ntf";
   end Note_Path;

   procedure Put_Line_Truncated (Text : String; Max_Col : Integer) is
   begin
      if Max_Col <= 0 or else Text'Length = 0 then
         return;
      elsif Text'Length <= Max_Col then
         Put (Text);
      else
         Put (Text (Text'First .. Text'First + Max_Col - 1));
      end if;
   end Put_Line_Truncated;

   procedure Wrap_And_Draw_Note
     (Note      : Unbounded_String;
      Start_Row : Integer;
      Max_Rows  : Integer;
      Max_Cols  : Integer)
   is
      Row   : Integer := 0;
      Index : Natural := 1;
      Text  : constant String := To_String (Note);
   begin
      if Max_Rows <= 0 or else Max_Cols <= 0 then
         return;
      end if;

      while Index <= Text'Length and then Row < Max_Rows loop
         declare
            Line_End   : Natural := Index;
            Last_Space : Natural := 0;
         begin
            while Line_End <= Text'Length loop
               exit when Integer (Line_End - Index + 1) > Max_Cols;

               if Text (Line_End) = ASCII.LF then
                  exit;
               end if;

               if Text (Line_End) = ' ' then
                  Last_Space := Line_End;
               end if;

               Line_End := Line_End + 1;
            end loop;

            if Line_End > Text'Length then
               Line_End := Text'Length;
            elsif Text (Line_End) = ASCII.LF then
               null;
            elsif Integer (Line_End - Index + 1) > Max_Cols then
               if Last_Space >= Index then
                  Line_End := Last_Space;
               else
                  Line_End := Index + Max_Cols - 1;
               end if;
            else
               Line_End := Line_End - 1;
            end if;

            Terminal.Move_Cursor (Positive (Start_Row + Row), 1);
            Put_Line_Truncated (Text (Index .. Line_End), Max_Cols);

            if Line_End <= Text'Length and then Text (Line_End) = ASCII.LF then
               Index := Line_End + 1;
            elsif Line_End < Text'Length then
               Index := Line_End + 1;
               if Index <= Text'Length and then Text (Index) = ' ' then
                  Index := Index + 1;
               end if;
            else
               Index := Text'Length + 1;
            end if;

            Row := Row + 1;
         end;
      end loop;

      if Index <= Text'Length then
         Terminal.Move_Cursor (Positive (Start_Row + Row), 1);
         Put ("... (note truncated)");
      end if;
   end Wrap_And_Draw_Note;

   procedure Draw_Screen is
      Total_Rows   : Integer := Integer (Terminal.Rows);
      Total_Cols   : Integer := Integer (Terminal.Cols);
      Split_Row    : Integer;
      Bottom_Start : Integer;
      Bottom_Rows  : Integer;
      List_Height  : Integer;

      First_Visible : Directory_List.File_Index := Files'First;
      Selected_Name : constant String := To_String (Files (Current));
      Note          : constant Unbounded_String := Note_Loader.Load_Note (Selected_Name);
   begin
      if Total_Rows < 4 then
         Total_Rows := 4;
      end if;

      if Total_Cols < 20 then
         Total_Cols := 20;
      end if;

      Split_Row := (Total_Rows + 1) / 2;
      if Split_Row < 2 then
         Split_Row := 2;
      end if;

      Bottom_Start := Split_Row + 1;
      Bottom_Rows := Total_Rows - Split_Row;
      List_Height := Split_Row - 2;

      if List_Height < 1 then
         List_Height := 1;
      end if;

      Terminal.Clear_Screen;
      Terminal.Hide_Cursor;

      Terminal.Move_Cursor (1, 1);
      Put ("Files in current directory  |  j down  k up  q quit");

      if Files'Length > Directory_List.File_Index (List_Height) then
         if Current > First_Visible + Directory_List.File_Index (List_Height) - 1 then
            First_Visible :=
              Current - Directory_List.File_Index (List_Height) + 1;
         end if;

         if Current < First_Visible then
            First_Visible := Current;
         end if;

         if First_Visible + Directory_List.File_Index (List_Height) - 1 > Files'Last then
            First_Visible :=
              Files'Last - Directory_List.File_Index (List_Height) + 1;
         end if;
      end if;

      for Offset in 0 .. List_Height - 1 loop
         declare
            Item_Pos : constant Integer := Integer (First_Visible) + Offset;
            Row      : constant Positive := Positive (Offset + 2);
         begin
            exit when Item_Pos > Files'Last;

            Terminal.Move_Cursor (Row, 1);

            if Directory_List.File_Index (Item_Pos) = Current then
               Terminal.Set_Reverse_Video (True);
               Put ('>');
            else
               Put (' ');
            end if;

            Put (' ');
            Put_Line_Truncated
              (To_String (Files (Directory_List.File_Index (Item_Pos))),
               Total_Cols - 2);
            Terminal.Set_Reverse_Video (False);
         end;
      end loop;

      Terminal.Draw_Horizontal_Rule (Positive (Split_Row));

      Terminal.Move_Cursor (Positive (Split_Row), 1);
      Put ("Note: " & Note_Path (Selected_Name));

      Wrap_And_Draw_Note
        (Note,
         Start_Row => Bottom_Start + 1,
         Max_Rows  => Integer'Max (Bottom_Rows - 1, 0),
         Max_Cols  => Total_Cols);

      Flush;
   end Draw_Screen;

begin
   Terminal.Setup;

   begin
      Draw_Screen;

      while Running loop
         declare
            Key : constant Character := Terminal.Get_Key;
         begin
            case Key is
               when 'j' | 'J' =>
                  if Current < Files'Last then
                     Current := Current + 1;
                     Draw_Screen;
                  end if;

               when 'k' | 'K' =>
                  if Current > Files'First then
                     Current := Current - 1;
                     Draw_Screen;
                  end if;

               when 'q' | 'Q' | ASCII.ESC =>
                  Running := False;

               when others =>
                  null;
            end case;
         end;
      end loop;

   exception
      when E : others =>
         Terminal.Show_Cursor;
         Terminal.Restore;
         Terminal.Clear_Screen;
         Terminal.Move_Cursor (1, 1);
         Put_Line ("File browser stopped: " & Ada.Exceptions.Exception_Message (E));
         return;
   end;

   Terminal.Show_Cursor;
   Terminal.Restore;
   Terminal.Clear_Screen;
   Terminal.Move_Cursor (1, 1);
   Put_Line ("Goodbye.");

end File_Browser;
