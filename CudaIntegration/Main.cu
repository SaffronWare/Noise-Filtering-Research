#include "config.h"
#include <cmath>
#include <iostream>
#include "Render.cuh"
#include "Export.h"
#include "Analysis.h"
#include "Setup.h"


int main()
{


	RenderConfig config = Setup();
	RenderData data = Analysis::sampleConvergence(config, 100, "C:\\Users\\aryan\\SaffronWare\\Noise-Filtering-Path-Tracing\\Analysis\\uniform_ground_truth");

}