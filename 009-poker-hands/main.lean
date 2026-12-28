inductive Suit where
  | clubs
  | diamonds
  | hearts
  | spades
  deriving Ord
  deriving instance BEq for Suit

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
  deriving instance BEq for Value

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
  deriving instance BEq for HandKind

structure HandValue where
  kind: HandKind
  value: Value
  deriving Ord

structure Hand where
  cards: Vector Card 5
  sorted: ∀ (i j : Fin 5), i ≤ j → cards[i] ≤ cards[j]

def value(hand: Hand) : HandValue := sorry

theorem straight_flush (value: Hand → HandValue) :
  ∀ (hand : Hand),
    (
      ∀ (i j : Fin 5),
        hand.cards[i].suit == hand.cards[j].suit ∧
        (i ≠ j → hand.cards[i].value ≠ hand.cards[j].value)
    ) → (
      (value hand).kind == straightFlush ∧
      (value hand).value == hand.cards[4].value
    ) := sorry

def main : IO Unit := IO.println "foo"
