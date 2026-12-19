module Main where

import Control.DeepSeq (rnf, liftRnf)
import Control.Exception (SomeException, evaluate, try)
import Data.Data (Data, gmapQ, showConstr, toConstr)
import qualified Data.Array as Array
import qualified Data.Foldable as Foldable
import qualified Data.Graph as Graph
import qualified Data.Sequence as Sequence
import qualified Data.Sequence.Internal as SequenceInternal
import qualified Data.Sequence.Internal.Sorting as SequenceSorting
import qualified Data.Tree as Tree
import Data.List (sort)
import Data.String (fromString)
import System.IO (hPutStrLn, stderr)

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("containers graph/sequence: " ++ name)
  if ok then return () else error name

throws :: IO a -> IO Bool
throws action = do
  result <- try (action >> return ()) :: IO (Either SomeException ())
  return (case result of Left _ -> True; Right _ -> False)

reflect :: Data a => a -> String
reflect value = showConstr (toConstr value)

main :: IO ()
main = do
  let sequence = (0 Sequence.<| Sequence.fromList [1, 2, 3])
        Sequence.>< (Sequence.fromList [4, 5] Sequence.|> 6) :: Sequence.Seq Int
      (before, after) = Sequence.splitAt 3 sequence
      updated = Sequence.adjust' (+ 10) 2 sequence
  check "Sequence concatenation, splitting and persistent update"
    (Foldable.toList sequence == [0, 1, 2, 3, 4, 5, 6]
      && Foldable.toList before == [0, 1, 2]
      && Foldable.toList after == [3, 4, 5, 6]
      && Foldable.toList updated == [0, 1, 12, 3, 4, 5, 6]
      && SequenceInternal.lookup 2 sequence == Just 2)
  check "Sequence left and right views expose endpoints"
    (case (Sequence.viewl sequence, Sequence.viewr sequence) of
      (first Sequence.:< rest, front Sequence.:> last) ->
        first == 0 && last == 6 && Sequence.length rest == 6 && Sequence.length front == 6
      _ -> False)
  let tagged = Sequence.fromList [('b', 2), ('a', 1), ('c', 2)]
      sorted = SequenceSorting.sortOn snd tagged
  check "public sorting internals preserve stable ordering"
    (Foldable.toList sorted == [('a', 1), ('b', 2), ('c', 2)]
      && Foldable.toList (Sequence.sort (Sequence.fromList [3, 1, 2 :: Int])) == [1, 2, 3])
  let tree = Tree.Node 1 [Tree.Node 2 [], Tree.Node 3 [Tree.Node 4 []]]
        :: Tree.Tree Int
      unfolded = Tree.unfoldTree (\value -> (value, if value < 3 then [value + 1] else [])) (1 :: Int)
  check "Tree traversal, levels, folding and unfolding"
    (Tree.flatten tree == [1, 2, 3, 4]
      && Tree.levels tree == [[1], [2, 3], [4]]
      && Tree.foldTree (\value totals -> value + sum totals) tree == 10
      && Tree.flatten unfolded == [1, 2, 3])
  let edges = [(0, 1), (0, 2), (1, 3), (2, 3), (3, 4)]
      graph = Graph.buildG (0, 4) edges
      ordering = Graph.topSort graph
      position vertex = length (takeWhile (/= vertex) ordering)
  check "array-backed Graph traversal and topological sorting"
    (Graph.vertices graph == [0, 1, 2, 3, 4]
      && sort (Graph.edges graph) == edges
      && Array.elems (Graph.outdegree graph) == [2, 1, 1, 1, 0]
      && Array.elems (Graph.indegree graph) == [0, 1, 1, 2, 1]
      && Graph.path graph 0 4 && not (Graph.path graph 4 0)
      && sort ordering == [0, 1, 2, 3, 4]
      && all (\(from, to) -> position from < position to) edges)
  let cyclic = Graph.buildG (0, 4) [(0, 1), (1, 0), (1, 2), (2, 3), (3, 2), (3, 4)]
      components = sort (map (sort . Tree.flatten) (Graph.scc cyclic))
      keyed = Graph.stronglyConnComp [("a", 'a', ['b']), ("b", 'b', ['a', 'c']), ("c", 'c', [])]
  check "Graph strongly connected components preserve cyclic groups"
    (components == [[0, 1], [2, 3], [4]]
      && sort (map (sort . Graph.flattenSCC) keyed) == [["a", "b"], ["c"]])
  check "Graph, Tree and Sequence share the real base deep-evaluation interface"
    (rnf graph `seq` liftRnf (\value -> value `seq` ()) tree `seq`
      liftRnf (\value -> value `seq` ()) sequence `seq` True)
  deepTreeThrows <- throws (evaluate (rnf (Tree.Node (1 :: Int) [Tree.Node (error "deep Tree payload") []])))
  check "Tree NFData recursively forces descendant values" deepTreeThrows
  check "Sequence IsString constructs Unicode characters"
    (Foldable.toList (fromString "λx" :: Sequence.Seq Char) == "λx")
  check "Seq Data exposes empty and cons instead of its finger-tree representation"
    (reflect sequence == "<|" && reflect (Sequence.empty :: Sequence.Seq Int) == "empty"
      && gmapQ reflect (Sequence.singleton (42 :: Int)) == [reflect (42 :: Int), "empty"])
  check "ViewL and ViewR Data expose their public constructors and fields"
    (reflect (Sequence.viewl sequence) == "(:<)"
      && reflect (Sequence.viewr sequence) == "(:>)"
      && gmapQ reflect (Sequence.viewl sequence) == [reflect (0 :: Int), "<|"]
      && gmapQ reflect (Sequence.viewr sequence) == ["<|", reflect (6 :: Int)])
  check "Tree and PostOrder Data expose their public constructors"
    (reflect tree == "Node" && gmapQ reflect tree == [reflect (1 :: Int), reflect (Tree.subForest tree)]
      && reflect (Tree.PostOrder tree) == "PostOrder"
      && gmapQ reflect (Tree.PostOrder tree) == ["Node"])
  check "SCC Data preserves the public acyclic vertex constructor"
    (reflect (Graph.AcyclicSCC (42 :: Int)) == "AcyclicSCC"
      && gmapQ reflect (Graph.AcyclicSCC (42 :: Int)) == [reflect (42 :: Int)])
  putStrLn "containers-graph-sequence-ok"
