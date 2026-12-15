This set of codes deals with WAVEWATCH III data being pulled from Fabrice Ardhuin's ftp site of global runs.
webgrabww3.m makes requests to the ftp for a range of desired dates and pulls the global model results.
readWW3.m takes the model results as .nc files obtained with the aforementioned and applies various corrections
to model either primary or secondary microseism pressure at depth. 
ww3climatology.m calcualtes seasonal behaviour of wave-climate-derived pressure at depth calculated with readWW3.m.
makeglobalww3spect.m calculates global averages of readWW3.m outputs with proper treatment of spatial grids.
ww3climatology.m and readWW3.m are necessary to generate outputs used as inputs in the compare_acousticpressure_seastate.m
code of the thomasandrewlee/microseism directory associated with Lee et al. (submitted).
