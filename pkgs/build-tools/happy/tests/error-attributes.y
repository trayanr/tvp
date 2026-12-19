%name parseBad Start
%tokentype { Char }
%token a { 'a' }
%attributetype { Attributes }
%attribute value { Int }
%%
Start : a { notAnAssignment }
