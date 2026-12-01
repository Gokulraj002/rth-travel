import type { MetadataRoute } from "next";
import { getSite } from "@/lib/cms";

/** Lets the static build (`npm run build:static`) write this out as a file; no effect on `npm run build`. */
export const dynamic = "force-static";

export default async function robots(): Promise<MetadataRoute.Robots> {
  const site = await getSite();
  return {
    rules: { userAgent: "*", allow: "/" },
    sitemap: `${site.url}/sitemap.xml`,
    host: site.url,
  };
}
