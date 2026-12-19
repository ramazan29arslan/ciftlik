import type { NextConfig } from 'next';

const nextConfig: NextConfig = {
  // firebase-admin Node'un kendi modullerini kullaniyor, Edge'de calismaz.
  serverExternalPackages: ['firebase-admin'],
};

export default nextConfig;
