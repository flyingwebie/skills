import { httpRouter } from 'convex/server'
import { authComponent, createAuth } from './auth'

const http = httpRouter()

// Without this the app has no auth endpoints at all — every other file looks
// correct and nothing works.
authComponent.registerRoutes(http, createAuth)

export default http
