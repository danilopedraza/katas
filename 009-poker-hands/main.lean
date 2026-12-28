inductive Suit where
  | clubs
  | diamonds
  | hearts
  | spades
  deriving Ord
  deriving instance BEq for Suit

structure Card where
  value: Nat
  suit: Suit
  value_restricted: 2 ≤ value ∧ value ≤ 14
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
  value: Nat
  deriving Ord

structure Hand where
  cards: Vector Card 5
  sorted: ∀ (i j : Fin 5), i ≤ j → cards[i] ≤ cards[j]

def value(hand: Hand) : HandValue := sorry

theorem straight_flush :
  ∀ (hand : Hand),
    (
      ∀ (i j : Fin 5),
        hand.cards[i].suit == hand.cards[j].suit ∧
        (i ≤ j → hand.cards[j].value + i == hand.cards[i].value + j)
    ) → (
      (value hand).kind == HandKind.straightFlush ∧
      (value hand).value == hand.cards[4].value
    ) := sorry

def main : IO Unit := IO.println "foo"
