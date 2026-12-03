.pragma library
.import "freehand-base.js" as Base
.import "freehand-outline.js" as Outline
// https://github.com/steveruizok/perfect-freehand, tag v1.2.3, commit f56f097e0e211fffa1601b93883e4d9f9dccf122
// MIT; Copyright (c) 2021 Stephen Ruiz Ltd
// Types stripped, logic unchanged.


/**
 * ## getStroke
 * @description Get an array of points describing a polygon that surrounds the input points.
 * @param points An array of points (as `[x, y, pressure]` or `{x, y, pressure}`). Pressure is optional in both cases.
 * @param options (optional) An object with options.
 * @param options.size	The base size (diameter) of the stroke.
 * @param options.thinning The effect of pressure on the stroke's size.
 * @param options.smoothing	How much to soften the stroke's edges.
 * @param options.easing	An easing function to apply to each point's pressure.
 * @param options.simulatePressure Whether to simulate pressure based on velocity.
 * @param options.start Cap, taper and easing for the start of the line.
 * @param options.end Cap, taper and easing for the end of the line.
 * @param options.last Whether to handle the points as a completed stroke.
 */

function getStroke(
  points,
  options = {}
) {
  return Outline.getStrokeOutlinePoints(Base.getStrokePoints(points, options), options)
}
