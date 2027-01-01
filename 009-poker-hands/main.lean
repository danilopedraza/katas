inductive Suit where
  | clubs
  | diamonds
  | hearts
  | spades
  deriving Ord
  deriving instance BEq for Suit
  deriving instance DecidableEq for Suit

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

def isStraightFlush(hand: Hand) : Prop :=
  ∀ (i j : Fin 5),
    hand.cards[i].suit = hand.cards[j].suit ∧
    (i ≤ j → hand.cards[j].value + i = hand.cards[i].value + j)

instance (hand: Hand) : Decidable (isStraightFlush hand) := by
  unfold isStraightFlush
  infer_instance

def count(hand: Hand) (cardValue: Nat) : Nat :=
  hand.cards.toList.countP (fun card => card.value == cardValue)

-- Predicates that never hold together cannot match more cards than there are.
theorem countP_add_le_length_of_disjoint {α : Type} (p q : α → Bool)
    (h : ∀ x, p x = true → q x = false) :
    ∀ (l : List α), l.countP p + l.countP q ≤ l.length
  | [] => by simp
  | a :: l => by
      have ih := countP_add_le_length_of_disjoint p q h l
      have hq_len : List.countP q l ≤ l.length := List.countP_le_length
      simp only [List.length_cons]
      cases hpa : p a with
      | false =>
          rw [List.countP_cons_of_neg (Bool.eq_false_iff.mp hpa)]
          cases hqa : q a with
          | false => rw [List.countP_cons_of_neg (Bool.eq_false_iff.mp hqa)]; omega
          | true => rw [List.countP_cons_of_pos hqa]; omega
      | true =>
          rw [List.countP_cons_of_pos hpa,
            List.countP_cons_of_neg (Bool.eq_false_iff.mp (h a hpa))]
          omega

-- If some element of the list satisfies the predicate, the search returns one that does.
theorem find?_eq_some_of_mem {α : Type} (p : α → Bool) :
    ∀ (l : List α) (x : α), x ∈ l → p x = true →
      ∃ y, l.find? p = some y ∧ p y = true
  | [], x, hx, _ => by simp at hx
  | a :: l, x, hx, hpx => by
      by_cases hp : p a = true
      · exact ⟨a, by simp [hp], hp⟩
      · obtain ⟨y, hy, hpy⟩ :=
          find?_eq_some_of_mem p l x ((List.mem_cons.mp hx).resolve_left (fun e => hp (e ▸ hpx))) hpx
        exact ⟨y, by simp [hp, hy], hpy⟩

-- In a five-card hand, two values whose occurrence counts sum to more than 5 must coincide.
theorem eq_of_count_add_gt (hand : Hand) {a b m n : Nat}
    (ha : count hand a = m) (hb : count hand b = n) (h : m + n > 5) : a = b := by
  by_cases hab : a = b
  · exact hab
  · exfalso
    have hdis : ∀ c : Card, (c.value == a) = true → (c.value == b) = false := by
      intro c hca
      cases hcb : (c.value == b) with
      | true => exact absurd (beq_iff_eq.mp hcb) (by rw [(beq_iff_eq).mp hca]; exact hab)
      | false => rfl
    have hle := countP_add_le_length_of_disjoint
      (fun c => c.value == a) (fun c => c.value == b) hdis hand.cards.toList
    unfold count at ha hb
    rw [ha, hb, hand.cards.length_toList] at hle
    omega

def value(hand: Hand) : HandValue :=
  if isStraightFlush hand
  then ⟨HandKind.straightFlush, hand.cards[4].value⟩
  else if let some card := hand.cards.toList.find? (fun card => count hand card.value == 4)
  then ⟨HandKind.fourOfAKind, card.value⟩
  else if let some card := hand.cards.toList.find? (fun card => count hand card.value == 3)
  then ⟨HandKind.fullHouse, card.value⟩
  else ⟨HandKind.highCard, hand.cards[4].value⟩

theorem straight_flush :
  ∀ (hand : Hand),
    (
      ∀ (i j : Fin 5),
        hand.cards[i].suit = hand.cards[j].suit ∧
        (i ≤ j → hand.cards[j].value + i = hand.cards[i].value + j)
    ) → (
      (value hand).kind = HandKind.straightFlush ∧
      (value hand).value = hand.cards[4].value
    ) := by
  intro hand h
  have h' : isStraightFlush hand := h
  simp only [value, h', ite_true]
  exact ⟨trivial, trivial⟩

theorem four_of_a_kind :
  ∀ (hand: Hand) (cardValue: Nat),
    (
      ¬ isStraightFlush hand → (
        (count hand cardValue) = 4
      ) → (
        (value hand).kind = HandKind.fourOfAKind ∧
        (value hand).value = cardValue
      )
    ) := by
  intro hand cardValue hnsf hc
  -- The search in `value` finds a card, and its value is the four-time value.
  obtain ⟨c, hcm, hcc⟩ :=
    (List.countP_pos_iff (l := hand.cards.toList) (p := fun c : Card => c.value == cardValue)).mp
      (show 0 < count hand cardValue by omega)
  obtain ⟨found, hf, hpf⟩ :=
    find?_eq_some_of_mem (fun c : Card => count hand c.value == 4) hand.cards.toList c hcm
      (beq_iff_eq.mpr (by rw [(beq_iff_eq).mp hcc]; exact hc))
  have hfv : found.value = cardValue :=
    eq_of_count_add_gt hand (beq_iff_eq.mp hpf) hc (by omega)
  simp only [value, hnsf, ite_false, hf]
  exact ⟨trivial, hfv⟩

theorem full_house :
  ∀ (hand: Hand) (cardValue1 cardValue2: Nat),
    (
      ¬ isStraightFlush hand → (
        (count hand cardValue1) = 3 ∧
        (count hand cardValue2) = 2
      ) → (
        (value hand).kind = HandKind.fullHouse ∧
        (value hand).value = cardValue1
      )
    ) := by
  intro hand cardValue1 cardValue2 hnsf hc
  obtain ⟨hc1, hc2⟩ := hc
  -- Three cards have `cardValue1` and two have `cardValue2`, so no value occurs four times.
  have hno4 : ∀ c : Nat, count hand c ≠ 4 := by
    intro c h4
    by_cases hv1 : c = cardValue1
    · rw [hv1, hc1] at h4; omega
    · by_cases hv2 : c = cardValue2
      · rw [hv2, hc2] at h4; omega
      · exfalso
        have hdis : ∀ x : Card, (x.value == c) = true → (x.value == cardValue1) = false := by
          intro x hx
          cases hxb : (x.value == cardValue1) with
          | true => exact absurd (beq_iff_eq.mp hxb) (by rw [(beq_iff_eq).mp hx]; exact hv1)
          | false => rfl
        have hle := countP_add_le_length_of_disjoint
          (fun x => x.value == c) (fun x => x.value == cardValue1) hdis hand.cards.toList
        unfold count at h4 hc1
        rw [h4, hc1, hand.cards.length_toList] at hle
        omega
  -- The four-of-a-kind search finds nothing.
  have h4none : hand.cards.toList.find? (fun card => count hand card.value == 4) = none := by
    rw [List.find?_eq_none]
    intro card _ htrue
    exact hno4 card.value (beq_iff_eq.mp htrue)
  -- The search in `value` finds a card, and its value is the three-time value.
  obtain ⟨c, hcm, hcc⟩ :=
    (List.countP_pos_iff (l := hand.cards.toList) (p := fun c : Card => c.value == cardValue1)).mp
      (show 0 < count hand cardValue1 by omega)
  obtain ⟨found, hf, hpf⟩ :=
    find?_eq_some_of_mem (fun c : Card => count hand c.value == 3) hand.cards.toList c hcm
      (beq_iff_eq.mpr (by rw [(beq_iff_eq).mp hcc]; exact hc1))
  have hfv : found.value = cardValue1 :=
    eq_of_count_add_gt hand (beq_iff_eq.mp hpf) hc1 (by omega)
  simp only [value, hnsf, ite_false, h4none, hf]
  exact ⟨trivial, hfv⟩

def main : IO Unit := IO.println "foo"
