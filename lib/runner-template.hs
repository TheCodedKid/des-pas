{-# LANGUAGE FlexibleInstances #-}
{-# LANGUAGE OverloadedStrings #-}
module Main where

import Control.Concurrent (threadDelay)
import Sound.Tidal.Context

durationMicros :: Int
durationMicros = @@DURATION_MICROS@@

main :: IO ()
main = do
  tidal <- startTidal
    (superdirtTarget { oLatency = 0.1, oAddress = "127.0.0.1", oPort = 57120 })
    (defaultConfig { cFrameTimespan = 1/20, cVerbose = False })

  let p i pat  = streamReplace tidal i pat
      d1 pat   = p 1 (pat |< orbit 0)
      d2 pat   = p 2 (pat |< orbit 1)
      d3 pat   = p 3 (pat |< orbit 2)
      d4 pat   = p 4 (pat |< orbit 3)
      d5 pat   = p 5 (pat |< orbit 4)
      d6 pat   = p 6 (pat |< orbit 5)
      d7 pat   = p 7 (pat |< orbit 6)
      d8 pat   = p 8 (pat |< orbit 7)
      d9 pat   = p 9 (pat |< orbit 8)
      hush     = streamHush tidal
      setcps c = streamOnce tidal (cps (pure c))

  @@TIDAL_CODE@@

  threadDelay durationMicros
  hush
  threadDelay 500000
