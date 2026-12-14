function t=measure14(id,name,b,g,roi,band)
r=evaluateMetricsStep1(b,b,g,roi,band,any(g(:)),.10);
t=table(id,name,r.gtPx,r.TP,r.FP,r.excludedGtPx,r.gtCompCompletelyErased,r.matchedGtRegions1to1,r.unmatchedPredRegions,r.fpFirst512Px,r.fpTransitionBandPx,'VariableNames',split("id method gt tp fp lost erased match extra left band")');
end
