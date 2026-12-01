import type { MetadataRoute } from "next";
import { getSite } from "@/lib/cms";

/** Lets the static build (`npm run build:static`) write this out as a file; no effect on `npm run build`. */
export const dynamic = "force-static";

export default async function manifest(): Promise<MetadataRoute.Manifest> {
  const site = await getSite();
  return {
    name: site.name,
    short_name: "RTH",
    description: site.description,
    start_url: "/",
    scope: "/",
    display: "standalone",
    background_color: "#f6f8fb",
    theme_color: "#ffffff",
    categories: ["travel"],
    lang: "en-IN",
    icons: [
      { src: "/favicon.ico", sizes: "16x16 32x32 48x48", type: "image/x-icon" },
      { src: "/icon.png", sizes: "512x512", type: "image/png", purpose: "any" },
      { src: "/apple-icon.png", sizes: "180x180", type: "image/png" },
    ],
  };
}
