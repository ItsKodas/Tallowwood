import { Sign } from "@/components/Sign";

export default function NotFound() {
  return (
    <main id="main" className="page-top lost">
      <h1>Wrong turn</h1>
      <p>There&rsquo;s nothing at this address. The stop&rsquo;s back the way you came.</p>
      <Sign href="/">Turn back</Sign>
    </main>
  );
}
