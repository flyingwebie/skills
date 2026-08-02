import { defineSchema, defineTable } from 'convex/server'
import { v } from 'convex/values'

/**
 * Better Auth owns its own tables inside the component — do not redefine users,
 * sessions or accounts here. This schema is for your app's data.
 *
 * `profiles` links app-level state to a Better Auth user id. Keeping it separate
 * from the auth user means the auth component can be upgraded without touching
 * your data model.
 */
export default defineSchema({
  profiles: defineTable({
    userId: v.string(),
    displayName: v.optional(v.string()),
    locale: v.optional(v.string()),
    // A timestamp, not a boolean: you will want to know *when* someone
    // onboarded (cohorts, re-running a changed flow, debugging).
    onboardingCompletedAt: v.optional(v.number()),
  }).index('by_user', ['userId']),
})
