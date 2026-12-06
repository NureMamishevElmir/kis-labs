import { BrowserRouter, Navigate, Route, Routes } from "react-router-dom";
import { QueryClient, QueryClientProvider } from "@tanstack/react-query";

import Layout from "@/components/layout/Layout";
import AnalyticsPage from "@/pages/AnalyticsPage";
import CatalogPage from "@/pages/CatalogPage";
import PricePage from "@/pages/PricePage";
import RentalPage from "@/pages/RentalPage";

const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      retry: false,
      refetchOnWindowFocus: false,
    },
  },
});

const App = () => (
  <QueryClientProvider client={queryClient}>
    <BrowserRouter>
      <Routes>
        <Route element={<Layout />}>
          <Route path="/" element={<CatalogPage />} />
          <Route path="/rental" element={<RentalPage />} />
          <Route path="/analytics" element={<AnalyticsPage />} />
          <Route path="/price" element={<PricePage />} />
          <Route path="*" element={<Navigate to="/" replace />} />
        </Route>
      </Routes>
    </BrowserRouter>
  </QueryClientProvider>
);

export default App;
