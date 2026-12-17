import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  reactStrictMode: true,
  output: "standalone", // self-contained server.js for the VPS (see deploy/)
  outputFileTracingRoot: process.cwd(), // a stray lockfile higher up would nest the output otherwise
  poweredByHeader: false,
};

export default nextConfig;
