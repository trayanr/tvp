%name parseExpression Expression
%tokentype { Token }
%token number { Number $$ }
%token plus { Plus }
%token times { Times }

%%

Expression :: { Int }
  : Expression plus Expression { $1 + $3 }
  | Expression times Expression { $1 * $3 }
  | number { $1 }

{
data Token = Number Int | Plus | Times
  deriving (Eq, Ord, Show)
}
