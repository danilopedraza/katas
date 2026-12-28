inductive Suit where
  | clubs
  | diamonds
  | hearts
  | spades
  deriving Ord

inductive Value where
  | two
  | three
  | four
  | five
  | six
  | seven
  | eight
  | nine
  | ten
  | joker
  | queen
  | king
  | ace
  deriving Ord

structure Card where
  value: Value
  suit: Suit
  deriving Ord

instance : LE Card := leOfOrd

inductive HandKind where
  | highCard
  | pair
  | twoPairs
  | threeOfAKind
  | straight
  | flush
  | fullHouse
  | fourOfAKind
  | straightFlush
  deriving Ord

structure HandValue where
  kind: HandKind
  score: Nat
  deriving Ord

structure Hand where
  cards: Vector Card 5
  sorted: ∀ (i j : Fin 5), i ≤ j → cards[i] ≤ cards[j]

def value(hand: Hand) : HandValue := sorry

def main : IO Unit := IO.println "foo"
