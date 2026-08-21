with Ada.Strings.Unbounded;

package Note_Loader is

   -- Path to the note file: basename of File_Name without extension, plus ".ntf".
   function Note_File_Path (File_Name : String) return String;

   function Load_Note (File_Name : String) return Ada.Strings.Unbounded.Unbounded_String;

end Note_Loader;
