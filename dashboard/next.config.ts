import type { NextConfig } from 'next'

const nextConfig: NextConfig = {
  output: 'standalone',
  typedRoutes: true,
  // Required only for the local Playwright host used in dashboard verification.
  allowedDevOrigins: ['127.0.0.1'],
}

export default nextConfig
