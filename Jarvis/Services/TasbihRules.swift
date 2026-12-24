//
//  TasbihRules.swift
//  Jarvis
//
//  Правила счёта тасбиха: обычный счёт 33/99 и режим «После намаза»
//  33 / 33 / 34 (цель 100). Те же правила продублированы в виджете.
//

import Foundation

enum TasbihRules {

    static let phrases = ["Субхана-Ллах", "Альхамдулиллях", "Аллаху Акбар"]
    static let chainStarts = [0, 33, 66]
    static let chainTargets = [33, 33, 34]
    static let chainGoal = 100

    static func isChain(goal: Int) -> Bool {
        goal == chainGoal
    }

    static func phaseIndex(count: Int) -> Int {
        if count < 33 { return 0 }
        if count < 66 { return 1 }
        return 2
    }

    static func phrase(count: Int, goal: Int) -> String {
        if isChain(goal: goal) {
            return phrases[min(phaseIndex(count: count), phrases.count - 1)]
        }
        let index = max(0, count) / 33
        return phrases[index % phrases.count]
    }

    static func shownCount(count: Int, goal: Int) -> Int {
        if isChain(goal: goal) {
            return max(0, count - chainStarts[min(phaseIndex(count: count), chainStarts.count - 1)])
        }
        return count
    }

    static func progress(count: Int, goal: Int) -> Double {
        let target = isChain(goal: goal)
            ? chainTargets[min(phaseIndex(count: count), chainTargets.count - 1)]
            : max(1, goal)
        return min(1, max(0, Double(shownCount(count: count, goal: goal)) / Double(target)))
    }

    static func next(count: Int, goal: Int) -> Int {
        if isChain(goal: goal) {
            return count + 1 >= chainGoal ? 0 : count + 1
        }
        return count + 1
    }
}
