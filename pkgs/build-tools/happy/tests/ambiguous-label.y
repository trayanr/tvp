%name parseExpression Expression
%tokentype { Token }
%token number { Number $$ }
%token plus { Plus }
%token times { Times }

%%

-- Label mode supplies child forest indices to semantic actions. Retain the
-- actual labels and evaluate them through the returned forest in Main.
Expression :: { ExpressionLabel }
  : Expression plus Expression { Add $1 $3 }
  | Expression times Expression { Multiply $1 $3 }
  | number { Value $1 }

{
data Token = Number Int | Plus | Times
  deriving (Eq, Ord, Show)

data ExpressionLabel
  = Value Int
  | Add ForestId ForestId
  | Multiply ForestId ForestId
  deriving Show
}
