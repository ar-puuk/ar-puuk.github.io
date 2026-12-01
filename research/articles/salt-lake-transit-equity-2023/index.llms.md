## Key Findings

[![Map of Salt Lake County shaded by 2SFCA accessibility to UTA TRAX light rail stations: the highest values, up to about 50, cluster in downtown Salt Lake City, with smaller pockets along the north-south line toward Murray and Sandy, and near-zero values across the rest of the county.](trax_2sfca_accessibility.png)](trax_2sfca_accessibility.png "Figure 1: Accessibility to UTA TRAX stations, measured with the two-step floating catchment area (2SFCA) index; blue dots are TRAX stations.")

Figure 1: Accessibility to UTA TRAX stations, measured with the two-step floating catchment area (2SFCA) index; blue dots are TRAX stations.

- **Equitable Transit Access**: Found little evidence of inequitable access to light rail stations in Salt Lake County, with accessibility generally higher in areas with higher concentrations of low-income and ethnic minority populations
- **Vehicle Ownership Correlation**: Discovered statistically significant positive associations between higher transit accessibility and households without private motor vehicles, suggesting the system serves those most dependent on public transit
- **Spatial Clustering**: Identified spatial clustering of accessibility around downtown Salt Lake City, University of Utah area, and southbound towards Murray and Sandy areas
- **Methodological Innovation**: Successfully applied the 2SFCA method and spatial regression models to transportation equity analysis, providing a more comprehensive approach than traditional methods

## Research Context

This study addresses a critical gap in transit equity research by examining the UTA TRAX light rail system in Salt Lake County. With 12% of renter households and 2% of owner-occupied households having no car access, understanding the equitable distribution of transit infrastructure is crucial for transportation planning in the region.

## Methods and Data

``` mermaid
%% Methods workflow for the Salt Lake County transit equity article.
%% Included in index.qmd by a mermaid cell with `%%| file: methods-workflow.mmd`.
%% Edges point at the 2SFCA and regression subgraphs, not at the nodes inside them:
%% Mermaid only honours a subgraph's own `direction LR` when no edge crosses into it.
flowchart TB
  subgraph data["Data sources"]
    direction LR
    acs["2019 5-year ACS<br/>demographics"]
    gtfs["UTA GTFS<br/>service frequency"]
    ugrc["Utah Geospatial<br/>Research Center<br/>transit layers"]
    ors["OpenRouteService API<br/>walking isochrones"]
  end

  demand["Demand<br/>population and<br/>8 equity indicators"]
  supply["Supply<br/>TRAX stations<br/>and their service"]
  catch["15-minute walking<br/>catchments around<br/>each station"]

  subgraph fca["2SFCA method"]
    direction LR
    s1["Step 1<br/>supply-to-demand<br/>ratio for each<br/>station catchment"]
    s2["Step 2<br/>sum the ratios<br/>of the stations<br/>each area can reach"]
    s1 --> s2
  end

  idx["Accessibility index<br/>per area"]

  subgraph model["Spatial regression"]
    direction LR
    ols["OLS<br/>baseline"]
    sp["Spatial lag and<br/>spatial error models<br/>for spatial<br/>autocorrelation"]
    ols --> sp
  end

  out["Who has better access<br/>to light rail?"]

  acs --> demand
  gtfs --> supply
  ugrc --> supply
  ors --> catch

  demand --> fca
  supply --> fca
  catch --> fca
  fca --> idx
  idx --> model
  demand -. "equity indicators" .-> model
  model --> out

  classDef source fill:transparent,stroke-dasharray:4 3
  classDef result font-weight:bold
  class acs,gtfs,ugrc,ors source
  class idx,out result
```

Figure 2: How the study fits together: four data sources feed the demand, supply and walking-catchment inputs; the 2SFCA method turns them into an accessibility index; spatial regression then relates that index to the equity indicators. Dashed boxes are external data sources; the dotted arrow carries the equity indicators straight into the regression.

The 2SFCA method is a novel application in transportation planning: it captures both the supply and the demand side of accessibility. Station catchments are network-based 15-minute walking areas built with the OpenRouteService API, and the spatial lag and spatial error models address the limitation of a traditional OLS regression, which ignores spatial autocorrelation.

**Social Equity Indicators:**

Eight comprehensive indicators including household income, race, ethnicity, age, employment, education, vehicle ownership, and homeownership status.

**Tools Used:**

- R (v4.2.1) with packages including tidyverse, tidycensus, and spatial analysis libraries
- QGIS (3.22.2) for geospatial analysis

## Policy Implications

The findings suggest that Salt Lake County’s transit investments have achieved a relatively equitable distribution compared to similar studies in Chicago, Brisbane, Perth, and Auckland. This may be attributed to the long history of coordination among government agencies and the influence of historical streetcar networks on development patterns.

The research provides evidence that can inform future transit planning decisions and demonstrates the importance of using robust spatial analytical methods for equity assessments.

## Citation

BibTeX citation:

``` quarto-appendix-bibtex
@article{afrin_zinia2023,
  author = {Afrin Zinia, Faria and Bhandari, Pukar and Prosper Tuffour,
    Justice and Hong, Andy},
  publisher = {SAGE Publications},
  title = {Evaluating {Social} {Equity} of {Transit} {Accessibility:}
    {A} {Case} of {Salt} {Lake} {County,} {U.S.}},
  journal = {Transportation Research Record},
  volume = {2677},
  number = {12},
  pages = {806-814},
  date = {2023},
  url = {https://ar-puuk.github.io/research/articles/salt-lake-transit-equity-2023/},
  doi = {10.1177/03611981231170005},
  langid = {en-US},
  abstract = {Addressing social equity in public transportation remains
    a key challenge for many cities and planning organizations. In this
    study, we examined social equity dimensions of accessibility to
    light rail transit (LRT) stations in Salt Lake County, U.S., by
    employing two novel methods. First, we used the two-step floating
    catchment area (2SFCA) method to examine the interactions between
    the demand and supply of the public transit service. Second, we
    developed geospatial models to account for spatial bias in transit
    equity analysis. Results showed little evidence of inequitable
    access to LRT stations in Salt Lake County. The accessibility to LRT
    stations appeared to be generally higher in the downtown and transit
    catchment areas with a higher concentration of low-income and ethnic
    minority populations. Furthermore, we found statistically
    significant associations between higher transit accessibility and
    households which are not homeowners, and/or do not own a private
    motor vehicle. Our findings suggest that transit investments in Salt
    Lake County could leverage substantial transportation accessibility
    opportunities to achieve an equitable and sustainable future.}
}
```

For attribution, please cite this work as:

Afrin Zinia, Faria, Pukar Bhandari, Justice Prosper Tuffour, and Andy Hong. 2023. “Evaluating Social Equity of Transit Accessibility: A Case of Salt Lake County, U.S.” *Transportation Research Record* 2677 (12): 806–14. <https://doi.org/10.1177/03611981231170005>.
