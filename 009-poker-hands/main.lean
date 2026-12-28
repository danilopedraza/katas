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

def isStraightFlush(hand: Hand) : Prop :=
  ∀ (i j : Fin 5),
    hand.cards[i].suit == hand.cards[j].suit ∧
    (i ≤ j → hand.cards[j].value + i == hand.cards[i].value + j)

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
      have h0 : (if false = true then 1 else 0) = 0 := rfl
      simp only [List.countP_cons, List.length_cons]
      cases hpa : p a with
      | false =>
          cases hqa : q a <;> simp only [h0, ite_true] <;> omega
      | true =>
          cases hqa : q a with
          | true => exact absurd (h a hpa) (by rw [hqa]; exact Bool.noConfusion)
          | false => simp only [h0, ite_true]; omega

-- A predicate holding at least twice holds at two different positions.
theorem two_positions_of_two_countP {α : Type} (p : α → Bool) :
    ∀ (l : List α), 2 ≤ l.countP p →
      ∃ (i j : Nat) (hi : i < l.length) (hj : j < l.length),
        i < j ∧ p l[i] = true ∧ p l[j] = true
  | [] => by simp
  | a :: l => by
      intro h
      have h0 : (if false = true then 1 else 0) = 0 := rfl
      have h1 : (if true = true then 1 else 0) = 1 := rfl
      simp only [List.countP_cons] at h
      cases hpa : p a with
      | true =>
          rw [hpa, h1] at h
          obtain ⟨b, hb, pb⟩ := (List.countP_pos_iff (p := p) (l := l)).mp (by omega)
          obtain ⟨j, hj, rfl⟩ := List.getElem_of_mem (l := l) hb
          refine ⟨0, j + 1, by simp, by simp only [List.length_cons]; omega, by omega, ?_, ?_⟩
          · rw [List.getElem_cons_zero a l (by simp)]
            exact hpa
          · rw [List.getElem_cons_succ a l j (by simp only [List.length_cons]; omega)]
            exact pb
      | false =>
          rw [hpa, h0, Nat.add_zero] at h
          obtain ⟨i, j, hi, hj, hij, hpi, hpj⟩ := two_positions_of_two_countP p l h
          refine ⟨i + 1, j + 1, by simp only [List.length_cons]; omega,
            by simp only [List.length_cons]; omega, by omega, ?_, ?_⟩
          · rw [List.getElem_cons_succ a l i (by simp only [List.length_cons]; omega)]
            exact hpi
          · rw [List.getElem_cons_succ a l j (by simp only [List.length_cons]; omega)]
            exact hpj

-- In a five-card hand, at most one value can occur four times.
theorem eq_of_count_four (hand : Hand) {a b : Nat}
    (ha : count hand a = 4) (hb : count hand b = 4) : a = b := by
  cases Classical.em (a = b) with
  | inl h => exact h
  | inr hab =>
      exfalso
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
  else ⟨HandKind.highCard, hand.cards[4].value⟩

theorem straight_flush :
  ∀ (hand : Hand),
    (
      ∀ (i j : Fin 5),
        hand.cards[i].suit == hand.cards[j].suit ∧
        (i ≤ j → hand.cards[j].value + i == hand.cards[i].value + j)
    ) → (
      (value hand).kind == HandKind.straightFlush ∧
      (value hand).value == hand.cards[4].value
    ) := by
  intro hand h
  have h' : isStraightFlush hand := h
  simp only [value, h', ite_true]
  constructor
  · decide
  · exact beq_self_eq_true _

theorem four_of_a_kind :
  ∀ (hand: Hand) (cardValue: Nat) (lb: 2 ≤ cardValue) (ub: cardValue ≤ 14),
    (
      (
        (count hand cardValue) == 4
      ) → (
        (value hand).kind == HandKind.fourOfAKind ∧
        (value hand).value == cardValue
      )
    ) := by
  intro hand cardValue _lb _ub h
  have hc : count hand cardValue = 4 := (beq_iff_eq).mp h
  -- A straight flush has different values at every pair of positions,
  -- so it cannot hold four cards of one value.
  have hnsf : ¬ isStraightFlush hand := by
    intro hsf
    obtain ⟨i, j, hi, hj, hij, hpi, hpj⟩ :=
      two_positions_of_two_countP (p := fun c : Card => c.value == cardValue) hand.cards.toList
        (show 2 ≤ count hand cardValue by omega)
    have hi5 : i < 5 := by rw [← hand.cards.length_toList]; exact hi
    have hj5 : j < 5 := by rw [← hand.cards.length_toList]; exact hj
    have hgi : hand.cards.toList[i] = hand.cards[i] :=
      Vector.getElem_toList (xs := hand.cards) (i := i) (by rw [hand.cards.length_toList]; exact hi5)
    have hgj : hand.cards.toList[j] = hand.cards[j] :=
      Vector.getElem_toList (xs := hand.cards) (i := j) (by rw [hand.cards.length_toList]; exact hj5)
    have hvi : hand.cards[(⟨i, hi5⟩ : Fin 5)].value = cardValue := by
      show hand.cards[i].value = cardValue
      rw [← hgi]
      exact (beq_iff_eq).mp hpi
    have hvj : hand.cards[(⟨j, hj5⟩ : Fin 5)].value = cardValue := by
      show hand.cards[j].value = cardValue
      rw [← hgj]
      exact (beq_iff_eq).mp hpj
    have heq := ((hsf (⟨i, hi5⟩ : Fin 5) (⟨j, hj5⟩ : Fin 5)).2 (Fin.le_of_lt hij))
    rw [hvi, hvj] at heq
    have heq' : cardValue + i = cardValue + j := (beq_iff_eq).mp heq
    omega
  -- Some card carries the four-time value, so the search in `value` finds one.
  have hex : ∃ c, c ∈ hand.cards.toList ∧ (count hand c.value == 4) = true := by
    obtain ⟨c, hcm, hcv⟩ :=
      (List.countP_pos_iff (l := hand.cards.toList) (p := fun c => c.value == cardValue)).mp
        (show 0 < count hand cardValue by omega)
    exact ⟨c, hcm, by rw [(beq_iff_eq).mp hcv]; exact h⟩
  have hfne : hand.cards.toList.find? (fun c => count hand c.value == 4) ≠ none := by
    intro hall
    obtain ⟨c, hcm, hcc⟩ := hex
    exact absurd hcc ((List.find?_eq_none).mp hall c hcm)
  cases hf : hand.cards.toList.find? (fun c => count hand c.value == 4) with
  | none => exact absurd hf hfne
  | some f =>
      have hpf : (count hand f.value == 4) = true :=
        List.find?_some (l := hand.cards.toList)
          (p := fun c : Card => count hand c.value == 4) hf
      have hfv : f.value = cardValue := eq_of_count_four hand ((beq_iff_eq).mp hpf) hc
      simp only [value, hnsf, ite_false, hf]
      constructor
      · decide
      · rw [hfv]
        exact beq_self_eq_true _

def main : IO Unit := IO.println "foo"
